using System.Net;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.AspNetCore.Mvc.ViewFeatures;
using ProyectoFinal_WEB.Helpers;

namespace ProyectoFinal_WEB.Filtros
{
    /// <summary>
    /// Protege acciones o controladores que requieren sesión iniciada.
    /// Uso:
    ///   [SesionActiva]                                       → cualquier usuario autenticado
    ///   [SesionActiva(Rol = SesionHelper.RolAdministrador)]  → solo administradores
    /// Si el token venció, cierra la sesión y envía al inicio de sesión (CU-03, flujo 1a).
    /// Si un administrador desactivó la cuenta (CU-13), también la cierra e indica el motivo.
    /// </summary>
    [AttributeUsage(AttributeTargets.Class | AttributeTargets.Method)]
    public class SesionActivaAttribute : ActionFilterAttribute
    {
        public const string MensajeUsuarioDesactivado = "Su usuario fue desactivado. Si cree que es un error, comuníquese con el administrador.";

        /// <summary>Encabezado con el que la API indica que el 401 se debe a una cuenta desactivada.</summary>
        private const string EncabezadoUsuarioDesactivado = "X-Usuario-Desactivado";

        /// <summary>Evita consultar la API dos veces cuando el filtro está en la clase y en la acción.</summary>
        private const string ClaveVerificada = "SesionActiva.Verificada";

        public string? Rol { get; set; }

        public override async Task OnActionExecutionAsync(ActionExecutingContext context, ActionExecutionDelegate next)
        {
            var httpContext = context.HttpContext;
            var sesion = httpContext.Session;

            if (!sesion.EstaAutenticado())
            {
                var teniaSesion = !string.IsNullOrEmpty(sesion.GetString(SesionHelper.Token));
                CerrarSesion(context, teniaSesion
                    ? "Su sesión expiró. Inicie sesión nuevamente."
                    : "Debe iniciar sesión para continuar.");
                return;
            }

            if (!httpContext.Items.ContainsKey(ClaveVerificada))
            {
                httpContext.Items[ClaveVerificada] = true;

                if (await UsuarioDesactivadoAsync(httpContext))
                {
                    CerrarSesion(context, MensajeUsuarioDesactivado);
                    return;
                }
            }

            if (!string.IsNullOrEmpty(Rol) && sesion.GetString(SesionHelper.Rol) != Rol)
            {
                context.Result = new RedirectToActionResult("Index", "Home", null);
                return;
            }

            await next();
        }

        /// <summary>
        /// Pregunta a la API si el usuario de la sesión sigue activo (api/Cuenta/VerificarSesion).
        /// Si la API no responde se deja pasar: la pantalla mostrará su propio error al consultar los datos.
        /// </summary>
        public static async Task<bool> UsuarioDesactivadoAsync(HttpContext httpContext)
        {
            var configuracion = httpContext.RequestServices.GetRequiredService<IConfiguration>();
            var cliente = httpContext.RequestServices.GetRequiredService<IHttpClientFactory>().CreateClient();
            cliente.AgregarToken(httpContext);

            try
            {
                using var respuesta = await cliente.GetAsync(configuracion["Variables:ApiBaseUrl"] + "Cuenta/VerificarSesion");

                return respuesta.StatusCode == HttpStatusCode.Unauthorized
                    && respuesta.Headers.Contains(EncabezadoUsuarioDesactivado);
            }
            catch (HttpRequestException)
            {
                return false;
            }
        }

        /// <summary>Limpia la sesión y envía al inicio de sesión con el motivo.</summary>
        private static void CerrarSesion(ActionExecutingContext context, string mensaje)
        {
            var httpContext = context.HttpContext;
            httpContext.Session.Clear();

            var tempData = httpContext.RequestServices.GetRequiredService<ITempDataDictionaryFactory>().GetTempData(httpContext);
            tempData["MensajeError"] = mensaje;

            context.Result = new RedirectToActionResult("IniciarSesion", "Cuenta", null);
        }
    }
}
