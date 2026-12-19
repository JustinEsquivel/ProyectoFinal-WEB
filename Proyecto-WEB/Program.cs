var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllersWithViews();
builder.Services.AddHttpClient();
builder.Services.AddSingleton<ProyectoFinal_WEB.Helpers.AlmacenImagenes>();

// La sesión guarda el token JWT y los datos del usuario autenticado
builder.Services.AddSession(options =>
{
    options.IdleTimeout = TimeSpan.FromMinutes(60);
    options.Cookie.HttpOnly = true;
    options.Cookie.IsEssential = true;
});

var app = builder.Build();

if (!app.Environment.IsDevelopment())
{
    app.UseHsts();
}

// Los errores de la WEB se registran en BitacoraError (por medio de la API) y se muestra la vista Error
app.UseExceptionHandler("/Error/CapturarError");

app.UseHttpsRedirection();

// Imágenes subidas por el administrador: viven fuera de wwwroot (Storage/imagenes) para que no
// se sobrescriban al publicar, y se sirven en /subidas con un PhysicalFileProvider
var carpetaImagenes = ProyectoFinal_WEB.Helpers.AlmacenImagenes.ObtenerCarpeta(app.Environment);
Directory.CreateDirectory(carpetaImagenes);
app.UseStaticFiles(new StaticFileOptions
{
    FileProvider = new Microsoft.Extensions.FileProviders.PhysicalFileProvider(carpetaImagenes),
    RequestPath = ProyectoFinal_WEB.Helpers.AlmacenImagenes.RutaPublica
});

app.UseRouting();

app.UseSession();

app.UseAuthorization();

app.MapStaticAssets();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}")
    .WithStaticAssets();

app.Run();
