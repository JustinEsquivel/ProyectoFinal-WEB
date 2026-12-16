using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.WebUtilities;
using ProyectoFinal_WEB.Filtros;
using ProyectoFinal_WEB.Helpers;
using ProyectoFinal_WEB.Models.Admin;
using ProyectoFinal_WEB.Models.Pedidos;
using System.Globalization;
using System.Net;

namespace ProyectoFinal_WEB.Controllers
{
	/// <summary>Presenta la gestión administrativa de pedidos.</summary>
	[SesionActiva(Rol = SesionHelper.RolAdministrador)]
	public class AdminPedidoController(
		HttpClient client,
		IConfiguration configuration) : Controller
	{
		#region Consultar pedidos

		/// <summary>Muestra los pedidos y aplica los filtros seleccionados.</summary>
		[HttpGet]
		public async Task<IActionResult> Index(
			AdminPedidoListadoViewModel modelo)
		{
			if (modelo.EstadoPedidoId.HasValue &&
				(modelo.EstadoPedidoId.Value < 1 ||
				 modelo.EstadoPedidoId.Value > 5))
			{
				ModelState.AddModelError(
					string.Empty,
					"Seleccione un estado válido.");
			}

			if (modelo.Desde.HasValue && modelo.Hasta.HasValue &&
				modelo.Desde.Value.Date > modelo.Hasta.Value.Date)
			{
				ModelState.AddModelError(
					string.Empty,
					"La fecha inicial no puede ser mayor que la fecha final.");
			}

			if (!ModelState.IsValid)
				return View(modelo);

			var filtros = new Dictionary<string, string?>();

			if (modelo.EstadoPedidoId.HasValue)
			{
				filtros["estadoPedidoId"] =
					modelo.EstadoPedidoId.Value.ToString();
			}

			if (modelo.Desde.HasValue)
			{
				filtros["desde"] = modelo.Desde.Value.ToString(
					"yyyy-MM-dd",
					CultureInfo.InvariantCulture);
			}

			if (modelo.Hasta.HasValue)
			{
				filtros["hasta"] = modelo.Hasta.Value.ToString(
					"yyyy-MM-dd",
					CultureInfo.InvariantCulture);
			}

			client.AgregarToken(HttpContext);

			var url = QueryHelpers.AddQueryString(
				UrlApi("AdminPedido/Listar"),
				filtros);

			using var respuesta = await client.GetAsync(url);

			if (respuesta.StatusCode is
				HttpStatusCode.Unauthorized or HttpStatusCode.Forbidden)
			{
				return StatusCode((int)respuesta.StatusCode);
			}

			if (!respuesta.IsSuccessStatusCode)
			{
				ModelState.AddModelError(
					string.Empty,
					"No se pudieron consultar los pedidos.");

				return View(modelo);
			}

			modelo.Pedidos =
				await respuesta.Content
					.ReadFromJsonAsync<List<PedidoViewModel>>() ?? [];

			return View(modelo);
		}

		/// <summary>Muestra los productos y los datos del pedido.</summary>
		[HttpGet]
		public async Task<IActionResult> Detalle(int id)
		{
			client.AgregarToken(HttpContext);

			using var respuesta = await client.GetAsync(
				UrlApi($"AdminPedido/Detalle/{id}"));

			if (!respuesta.IsSuccessStatusCode)
				return StatusCode((int)respuesta.StatusCode);

			var modelo = await respuesta.Content
				.ReadFromJsonAsync<PedidoDetalleViewModel>();

			if (modelo == null)
				return NotFound();

			return View(modelo);
		}

		/// <summary>Devuelve el estado guardado para actualizar la pantalla.</summary>
		[HttpGet]
		[ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
		public async Task<IActionResult> EstadoActual(int id)
		{
			client.AgregarToken(HttpContext);

			using var respuesta = await client.GetAsync(
				UrlApi($"AdminPedido/Detalle/{id}"));

			if (!respuesta.IsSuccessStatusCode)
			{
				return StatusCode(
					(int)respuesta.StatusCode,
					new { mensaje = "No se pudo consultar el pedido." });
			}

			var detalle = await respuesta.Content
				.ReadFromJsonAsync<PedidoDetalleViewModel>();

			if (detalle == null)
				return NotFound();

			return Json(detalle.Pedido);
		}

		#endregion

		#region Actualizar pedidos

		/// <summary>Solicita avanzar al siguiente estado del pedido.</summary>
		[HttpPost]
		[ValidateAntiForgeryToken]
		public async Task<IActionResult> CambiarEstado(
			AdminPedidoCambioViewModel modelo)
		{
			if (!ModelState.IsValid)
			{
				return BadRequest(new
				{
					mensaje = "Los datos del pedido no son válidos."
				});
			}

			client.AgregarToken(HttpContext);

			using var respuesta = await client.PutAsJsonAsync(
				UrlApi("AdminPedido/CambiarEstado"),
				modelo);

			if (!respuesta.IsSuccessStatusCode)
				return await ResponderError(respuesta);

			return Json(new
			{
				mensaje = "El estado del pedido se actualizó."
			});
		}

		/// <summary>Cancela el pedido mediante la operación compartida.</summary>
		[HttpPost]
		[ValidateAntiForgeryToken]
		public async Task<IActionResult> Cancelar(int id)
		{
			if (id <= 0)
			{
				return BadRequest(new
				{
					mensaje = "El pedido no es válido."
				});
			}

			client.AgregarToken(HttpContext);

			using var solicitud = new HttpRequestMessage(
				HttpMethod.Put,
				UrlApi($"Pedido/Cancelar/{id}"));

			using var respuesta = await client.SendAsync(solicitud);

			if (!respuesta.IsSuccessStatusCode)
				return await ResponderError(respuesta);

			return Json(new
			{
				mensaje =
					"El pedido se canceló y se devolvieron las existencias."
			});
		}

		#endregion

		#region Métodos de apoyo

		/// <summary>Construye una dirección de la API configurada.</summary>
		private string UrlApi(string ruta)
		{
			return configuration["Variables:ApiBaseUrl"]!
				.TrimEnd('/') + "/" + ruta;
		}

		/// <summary>Devuelve las validaciones de negocio sin exponer errores internos.</summary>
		private async Task<IActionResult> ResponderError(
			HttpResponseMessage respuesta)
		{
			var mensaje = respuesta.StatusCode switch
			{
				HttpStatusCode.Unauthorized =>
					"La sesión expiró. Inicie sesión nuevamente.",
				HttpStatusCode.Forbidden =>
					"No tiene permiso para realizar esta operación.",
				HttpStatusCode.NotFound =>
					"El pedido no existe.",
				_ => "No se pudo completar la operación. Revise el estado actual."
			};

			if ((int)respuesta.StatusCode == 422 &&
				respuesta.Content.Headers.ContentType?.MediaType ==
				"text/plain")
			{
				mensaje = await respuesta.Content.ReadAsStringAsync();
			}

			return StatusCode(
				(int)respuesta.StatusCode,
				new { mensaje });
		}

		#endregion
	}
}