using Microsoft.AspNetCore.Mvc;
using ProyectoFinal_WEB.Filtros;
using ProyectoFinal_WEB.Helpers;
using ProyectoFinal_WEB.Models;
using ProyectoFinal_WEB.Models.Pedidos;
using System.Net;

namespace ProyectoFinal_WEB.Controllers
{
    /// <summary>
    /// Confirmación de pedidos para retiro (CU-08) y contador de pendientes del administrador.
    /// </summary>
    [SesionActiva]
    public class PedidoController(HttpClient _httpClient, IConfiguration _configuration) : Controller
    {
        #region Confirmar Pedido (CU-08)

        /// <summary>Muestra el resumen del carrito y solicita la fecha de retiro.</summary>
        [HttpGet]
        [SesionActiva(Rol = SesionHelper.RolCliente)]
        public IActionResult Confirmar()
        {
            var productos = ConsultarCarrito();

            if (productos == null)
                return SesionExpirada();

            var error = ValidarCarrito(productos);
            if (error != null)
            {
                TempData["ErrorCarrito"] = error;
                return RedirectToAction("Index", "Carrito");
            }

            var modelo = new ConfirmarPedidoViewModel { Productos = productos, HoraCierre = ObtenerHoraCierre() };
            modelo.FechaRetiro = modelo.FechaMinima;

            return View(modelo);
        }

        /// <summary>
        /// Envía la confirmación a la API. Si alguna existencia cambió mientras tanto,
        /// la API no crea el pedido y se muestra qué productos hay que ajustar.
        /// </summary>
        [HttpPost]
        [ValidateAntiForgeryToken]
        [SesionActiva(Rol = SesionHelper.RolCliente)]
        public IActionResult Confirmar(ConfirmarPedidoViewModel modelo)
        {
            modelo.HoraCierre = ObtenerHoraCierre();

            if (modelo.FechaRetiro.HasValue && modelo.YaCerro && modelo.FechaRetiro.Value.Date == DateTime.Today)
                ModelState.AddModelError(nameof(modelo.FechaRetiro), $"El supermercado cierra a las {modelo.HoraCierreTexto}. Elija una fecha de retiro a partir de mañana.");
            else if (modelo.FechaRetiro.HasValue && (modelo.FechaRetiro.Value.Date < modelo.FechaMinima || modelo.FechaRetiro.Value.Date > modelo.FechaMaxima))
                ModelState.AddModelError(nameof(modelo.FechaRetiro), $"La fecha de retiro debe estar entre hoy y los próximos {ConfirmarPedidoViewModel.DiasMaximosRetiro} días.");

            if (ModelState.IsValid)
            {
                // Sin "using": si hay error, ConsultarCarrito() vuelve a usar el mismo HttpClient
                _httpClient.AgregarToken(HttpContext);

                var url = _configuration.GetValue<string>("Variables:ApiBaseUrl") + "Pedido/Confirmar";
                var response = _httpClient.PostAsJsonAsync(url, new { FechaRetiro = modelo.FechaRetiro!.Value.Date }).Result;

                if (response.StatusCode == HttpStatusCode.OK)
                {
                    var datos = response.Content.ReadFromJsonAsync<ConfirmarPedidoResponse>().Result!;

                    TempData["CorreoEnviado"] = datos.CorreoEnviado;
                    return RedirectToAction(nameof(Confirmacion), new { id = datos.PedidoId });
                }

                if (response.StatusCode == HttpStatusCode.Unauthorized)
                    return SesionExpirada();

                // 422: carrito vacío, fecha fuera de rango o productos sin existencias (CU-08, flujos 3a y 4a)
                ModelState.AddModelError(string.Empty, response.Content.ReadAsStringAsync().Result);
            }

            // Se vuelve a consultar el carrito para mostrar las cantidades y existencias actuales
            modelo.Productos = ConsultarCarrito() ?? [];

            if (modelo.Productos.Count == 0)
            {
                TempData["ErrorCarrito"] = "Su carrito está vacío.";
                return RedirectToAction("Index", "Carrito");
            }

            return View(modelo);
        }

        /// <summary>Pantalla final con el número de pedido, el detalle y la fecha de retiro.</summary>
        [HttpGet]
        [SesionActiva(Rol = SesionHelper.RolCliente)]
        public IActionResult Confirmacion(int id)
        {
            using var client = _httpClient;
            client.AgregarToken(HttpContext);

            var url = _configuration.GetValue<string>("Variables:ApiBaseUrl") + "Pedido/Detalle/" + id;
            var response = client.GetAsync(url).Result;

            if (response.StatusCode == HttpStatusCode.Unauthorized)
                return SesionExpirada();

            if (response.StatusCode != HttpStatusCode.OK)
                return RedirectToAction("Index", "Home");

            ViewBag.CorreoEnviado = TempData["CorreoEnviado"] as bool? ?? true;
            return View(response.Content.ReadFromJsonAsync<PedidoDetalleViewModel>().Result);
        }

        #endregion

        #region Contador de Pendientes (Administrador)

        /// <summary>
        /// Lo consulta notificaciones.js al cargar cada página del administrador, para iniciar el contador del menú.
        /// Después, SignalR lo mantiene actualizado sin recargar.
        /// </summary>
        [HttpGet]
        [SesionActiva(Rol = SesionHelper.RolAdministrador)]
        public IActionResult ContarPendientes()
        {
            using var client = _httpClient;
            client.AgregarToken(HttpContext);

            var url = _configuration.GetValue<string>("Variables:ApiBaseUrl") + "Pedido/ContarPendientes";
            var response = client.GetAsync(url).Result;

            if (response.StatusCode != HttpStatusCode.OK)
                return StatusCode((int)response.StatusCode);

            return Json(response.Content.ReadFromJsonAsync<int>().Result);
        }

        #endregion

        /// <summary>
        /// Productos del carrito del usuario, o null si la sesión de la API ya venció.
        /// No desecha el HttpClient porque se llama dentro de otras acciones.
        /// </summary>
        private List<CarritoProductoViewModel>? ConsultarCarrito()
        {
            _httpClient.AgregarToken(HttpContext);

            var url = _configuration.GetValue<string>("Variables:ApiBaseUrl") + "Carrito/Consultar";
            var response = _httpClient.GetAsync(url).Result;

            if (response.StatusCode == HttpStatusCode.Unauthorized)
                return null;

            response.EnsureSuccessStatusCode();
            return response.Content.ReadFromJsonAsync<List<CarritoProductoViewModel>>().Result ?? [];
        }

        /// <summary>Revisa en la WEB lo que ya se sabe del carrito, antes de pedir la fecha de retiro.</summary>
        private static string? ValidarCarrito(List<CarritoProductoViewModel> productos)
        {
            if (productos.Count == 0)
                return "Su carrito está vacío. Agregue productos antes de confirmar el pedido.";

            var conProblemas = productos
                .Where(producto => !producto.Activo || producto.Cantidad > producto.Existencias)
                .Select(producto => producto.Nombre)
                .ToList();

            if (conProblemas.Count > 0)
                return "Ajuste estos productos antes de confirmar: " + string.Join(", ", conProblemas) + ".";

            return null;
        }

        /// <summary>Hora de cierre del supermercado (Variables:HoraCierre); por defecto, las 20:00.</summary>
        private int ObtenerHoraCierre() => _configuration.GetValue<int?>("Variables:HoraCierre") ?? 20;

        private IActionResult SesionExpirada()
        {
            HttpContext.Session.Clear();
            TempData["MensajeError"] = "Su sesión expiró. Inicie sesión nuevamente.";
            return RedirectToAction("IniciarSesion", "Cuenta");
        }
    }
}
