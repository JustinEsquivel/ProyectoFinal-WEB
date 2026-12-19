using Dapper;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.Data.SqlClient;
using ProyectoFinal_API.Models;
using System.Security.Claims;
using Microsoft.IdentityModel.Tokens;
using ProyectoFinal_API.Hubs;
using ProyectoFinal_API.Middleware;
using ProyectoFinal_API.Services;
using Scalar.AspNetCore;
using System.Text;

var builder = WebApplication.CreateBuilder(args);

// Encabezado de la respuesta 401 cuando el usuario fue desactivado (CU-13)
const string EncabezadoUsuarioDesactivado = "X-Usuario-Desactivado";

// Configuración personal de cada integrante (cadena de conexión, correo).
// Este archivo NO se sube a GitHub (está en .gitignore).
builder.Configuration.AddJsonFile("appsettings.Local.json", optional: true, reloadOnChange: true);

builder.Services.AddControllers();

builder.Services.AddOpenApi();

builder.Services.AddScoped<ISeguridadService, SeguridadService>();
builder.Services.AddScoped<IBitacoraService, BitacoraService>();
builder.Services.AddScoped<ICorreoService, CorreoService>();
builder.Services.AddScoped<INotificacionService, NotificacionService>();

// Moderación de reseñas con Gemini: si no responde en 10 s, la reseña se guarda sin revisar
builder.Services.AddHttpClient<IModeracionService, ModeracionService>(c => c.Timeout = TimeSpan.FromSeconds(10));

// Notificaciones en tiempo real (pedidos nuevos y cambios de estado)
builder.Services.AddSignalR();

// El navegador se conecta al hub desde la WEB (otro puerto), por eso se permite ese origen
builder.Services.AddCors(options =>
{
    var origenes = builder.Configuration["Cors:Origenes"]!
        .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);

    options.AddPolicy("PoliticaWeb", policy =>
    {
        policy.WithOrigins(origenes)
              .AllowAnyHeader()
              .AllowAnyMethod()
              .AllowCredentials();
    });
});

// Seguridad por medio de JWT: la WEB envía el token en el encabezado Authorization: Bearer
builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = builder.Configuration.GetValue<string>("Jwt:Emisor"),
            ValidAudience = builder.Configuration.GetValue<string>("Jwt:Audiencia"),
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(builder.Configuration.GetValue<string>("Jwt:Clave")!)),
            ClockSkew = TimeSpan.Zero
        };

        // En el navegador, SignalR envía el token por query string (WebSockets no permite encabezados)
        options.Events = new JwtBearerEvents
        {
            OnMessageReceived = context =>
            {
                var token = context.Request.Query["access_token"];
                if (!string.IsNullOrEmpty(token) && context.HttpContext.Request.Path.StartsWithSegments("/hubs/notificaciones"))
                    context.Token = token;

                return Task.CompletedTask;
            },

            // CU-13: un usuario desactivado no puede seguir usando la API aunque su token no haya vencido
            OnTokenValidated = context =>
            {
                if (!int.TryParse(context.Principal?.FindFirstValue(ClaimTypes.NameIdentifier), out var usuarioId))
                {
                    context.Fail("El token no identifica al usuario.");
                    return Task.CompletedTask;
                }

                var configuracion = context.HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var conexion = new SqlConnection(configuracion.GetConnectionString("DefaultConnection"));

                var parametros = new DynamicParameters();
                parametros.Add("@UsuarioId", usuarioId);

                var usuario = conexion.QueryFirstOrDefault<UsuarioResponse>("sp_Usuario_ConsultarPorId", parametros);

                if (usuario is not { Activo: true })
                {
                    context.HttpContext.Items[EncabezadoUsuarioDesactivado] = true;
                    context.Fail("El usuario está desactivado.");
                }

                return Task.CompletedTask;
            },

            // La WEB lee este encabezado para avisar que la cuenta se desactivó (y no que la sesión venció)
            OnChallenge = context =>
            {
                if (context.HttpContext.Items.ContainsKey(EncabezadoUsuarioDesactivado))
                    context.Response.Headers[EncabezadoUsuarioDesactivado] = "true";

                return Task.CompletedTask;
            }
        };
    });

builder.Services.AddAuthorization();

var app = builder.Build();

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
    app.MapScalarApiReference();
}

// Administración de excepciones: captura cualquier error, lo guarda en BitacoraError y responde 500
app.UseMiddleware<ManejoErroresMiddleware>();

app.UseHttpsRedirection();

app.UseCors("PoliticaWeb");

app.UseAuthentication();

app.UseAuthorization();

app.MapControllers();

app.MapHub<NotificacionHub>("/hubs/notificaciones");

app.Run();
