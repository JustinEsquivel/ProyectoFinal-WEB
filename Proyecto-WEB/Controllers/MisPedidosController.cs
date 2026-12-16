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

    /// <summary>Muestra los pedidos del cliente.</summary>
    public Task<IActionResult> Index() => Consultar<List<PedidoViewModel>>("Listar");

    /// <summary>Muestra los productos del pedido.</summary>
    public Task<IActionResult> Detalle(int id) => Consultar<PedidoDetalleViewModel>("Detalle/" + id);

    /// <summary>Consulta la API con el token del cliente.</summary>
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

    /// <summary>Arma la dirección de la API.</summary>
    private string UrlApi(string accion) => configuration["Variables:ApiBaseUrl"] + "MisPedidos/" + accion;

    #endregion

    #region Cancelación

    /// <summary>Solicita la cancelación del pedido.</summary>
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
