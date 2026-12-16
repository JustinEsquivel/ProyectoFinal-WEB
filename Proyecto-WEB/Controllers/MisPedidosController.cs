using System.Net;
using Microsoft.AspNetCore.Mvc;
using ProyectoFinal_WEB.Filtros;
using ProyectoFinal_WEB.Helpers;
using ProyectoFinal_WEB.Models.Pedidos;

namespace ProyectoFinal_WEB.Controllers;

[SesionActiva(Rol = SesionHelper.RolCliente)]
[ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
public class MisPedidosController(HttpClient cliente, IConfiguration configuration) : Controller
{
    #region Consultas

    /// <summary>Muestra el historial del cliente conectado.</summary>
    public Task<IActionResult> Index() => Consultar<List<PedidoViewModel>>("Listar");

    /// <summary>Muestra los productos de un pedido propio.</summary>
    public Task<IActionResult> Detalle(int id) => Consultar<PedidoDetalleViewModel>("Detalle/" + id);

    /// <summary>Envía el token de sesión y procesa el resultado de una consulta.</summary>
    private async Task<IActionResult> Consultar<T>(string accion)
    {
        cliente.AgregarToken(HttpContext);
        using var respuesta = await cliente.GetAsync(UrlApi(accion));
        if (respuesta.StatusCode == HttpStatusCode.Unauthorized)
        {
            HttpContext.Session.Clear();
            TempData["MensajeError"] = "Su sesión expiró. Inicie sesión nuevamente.";
            return RedirectToAction("IniciarSesion", "Cuenta");
        }
        if (respuesta.StatusCode == HttpStatusCode.NotFound)
            return NotFound("El pedido no existe.");

        respuesta.EnsureSuccessStatusCode();
        return View(await respuesta.Content.ReadFromJsonAsync<T>());
    }

    /// <summary>Construye la ruta de la API para el cliente.</summary>
    private string UrlApi(string accion) => configuration["Variables:ApiBaseUrl"] + "MisPedidos/" + accion;

    #endregion

    #region Cancelación

    /// <summary>Comunica al modal el resultado de la cancelación.</summary>
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Cancelar(int id)
    {
        cliente.AgregarToken(HttpContext);
        using var respuesta = await cliente.PutAsync(UrlApi("Cancelar/" + id), null);
        if (respuesta.StatusCode == HttpStatusCode.Unauthorized)
        {
            HttpContext.Session.Clear();
            return Unauthorized();
        }
        if (respuesta.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.Conflict)
            return StatusCode((int)respuesta.StatusCode, await respuesta.Content.ReadAsStringAsync());

        respuesta.EnsureSuccessStatusCode();
        return NoContent();
    }

    #endregion
}
