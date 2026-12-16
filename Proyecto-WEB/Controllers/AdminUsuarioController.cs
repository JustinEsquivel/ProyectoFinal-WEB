using Microsoft.AspNetCore.Mvc;
using ProyectoFinal_WEB.Filtros;
using ProyectoFinal_WEB.Helpers;
using ProyectoFinal_WEB.Models.Admin;
using System.Net;

namespace ProyectoFinal_WEB.Controllers
{
	/// <summary>Presenta la administración de usuarios (CU-13).</summary>
	[SesionActiva(Rol = SesionHelper.RolAdministrador)]
	public class AdminUsuarioController(
		HttpClient client,
		IConfiguration configuration) : Controller
	{
		#region Consultar usuarios

		/// <summary>Muestra todos los usuarios. La búsqueda en vivo la hace admin-usuarios.js.</summary>
		[HttpGet]
		public async Task<IActionResult> Index()
		{
			client.AgregarToken(HttpContext);

			using var respuesta = await client.GetAsync(UrlApi("AdminUsuario/Listar"));

			if (respuesta.StatusCode is
				HttpStatusCode.Unauthorized or HttpStatusCode.Forbidden)
			{
				return SesionExpirada();
			}

			if (!respuesta.IsSuccessStatusCode)
			{
				ViewBag.Error = "No se pudieron consultar los usuarios.";
				return View(new List<AdminUsuarioViewModel>());
			}

			var usuarios = await respuesta.Content
				.ReadFromJsonAsync<List<AdminUsuarioViewModel>>() ?? [];

			return View(usuarios);
		}

		#endregion

		#region Actualizar usuarios

		/// <summary>Solicita el cambio de rol. Lo llama admin-usuarios.js con fetch.</summary>
		[HttpPost]
		[ValidateAntiForgeryToken]
		public async Task<IActionResult> CambiarRol(AdminUsuarioCambioRolViewModel modelo)
		{
			if (!ModelState.IsValid)
				return BadRequest(new { mensaje = "Los datos del usuario no son válidos." });

			client.AgregarToken(HttpContext);

			using var respuesta = await client.PutAsJsonAsync(
				UrlApi("AdminUsuario/CambiarRol"),
				modelo);

			return await Responder(respuesta);
		}

		/// <summary>Solicita activar o desactivar al usuario. Lo llama admin-usuarios.js con fetch.</summary>
		[HttpPost]
		[ValidateAntiForgeryToken]
		public async Task<IActionResult> CambiarEstado(AdminUsuarioCambioEstadoViewModel modelo)
		{
			if (!ModelState.IsValid)
				return BadRequest(new { mensaje = "Los datos del usuario no son válidos." });

			client.AgregarToken(HttpContext);

			using var respuesta = await client.PutAsJsonAsync(
				UrlApi("AdminUsuario/CambiarEstado"),
				modelo);

			return await Responder(respuesta);
		}

		#endregion

		#region Métodos de apoyo

		/// <summary>Construye una dirección de la API configurada.</summary>
		private string UrlApi(string ruta)
		{
			return configuration["Variables:ApiBaseUrl"]!
				.TrimEnd('/') + "/" + ruta;
		}

		/// <summary>Cierra la sesión vencida y envía al inicio de sesión.</summary>
		private IActionResult SesionExpirada()
		{
			HttpContext.Session.Clear();
			TempData["MensajeError"] = "Su sesión expiró. Inicie sesión nuevamente.";
			return RedirectToAction("IniciarSesion", "Cuenta");
		}

		/// <summary>
		/// Devuelve { mensaje } con el mismo código de la API.
		/// Los mensajes de éxito y de reglas (404 y 422) vienen de la API; el resto se reemplaza por uno genérico.
		/// </summary>
		private async Task<IActionResult> Responder(HttpResponseMessage respuesta)
		{
			var mensaje = respuesta.StatusCode switch
			{
				HttpStatusCode.OK or HttpStatusCode.NotFound or HttpStatusCode.UnprocessableEntity =>
					await respuesta.Content.ReadAsStringAsync(),
				HttpStatusCode.Unauthorized =>
					"La sesión expiró. Inicie sesión nuevamente.",
				HttpStatusCode.Forbidden =>
					"No tiene permiso para realizar esta operación.",
				_ => "No se pudo completar la operación."
			};

			return StatusCode((int)respuesta.StatusCode, new { mensaje });
		}

		#endregion
	}
}
