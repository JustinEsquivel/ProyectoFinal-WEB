using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using ProyectoFinal_API.Models.Admin;
using ProyectoFinal_API.Services;
using System.Data;
using System.Security.Claims;

namespace ProyectoFinal_API.Controllers
{
	/// <summary>Administra los usuarios desde el panel administrativo (CU-13).</summary>
	[ApiController]
	[Authorize(Roles = "Administrador")]
	[Route("api/[controller]")]
	public class AdminUsuarioController(IConfiguration configuration, INotificacionService notificacion) : ControllerBase
	{
		#region Consultar usuarios

		/// <summary>Lista los usuarios con su rol, fecha de registro y estado.</summary>
		[HttpGet("Listar")]
		public IActionResult Listar()
		{
			using var conexion = CrearConexion();

			var usuarios = conexion.Query<AdminUsuarioResponse>(
				"sp_AdminUsuario_Listar",
				commandType: CommandType.StoredProcedure);

			return Ok(usuarios);
		}

		#endregion

		#region Actualizar usuarios

		/// <summary>Cambia el rol de un usuario. El administrador no puede cambiar el suyo.</summary>
		[HttpPut("CambiarRol")]
		public IActionResult CambiarRol(CambiarRolUsuarioRequest modelo)
		{
			using var conexion = CrearConexion();

			var parametros = new DynamicParameters();
			parametros.Add("@UsuarioId", modelo.UsuarioId);
			parametros.Add("@RolId", modelo.RolId);
			parametros.Add("@AdminId", ObtenerUsuarioId());

			var resultado = conexion.QuerySingle<ResultadoAdminUsuario>(
				"sp_AdminUsuario_CambiarRol",
				parametros,
				commandType: CommandType.StoredProcedure);

			return Responder(resultado, "El rol del usuario se actualizó. El cambio se aplica la próxima vez que inicie sesión.");
		}

		/// <summary>
		/// Activa o desactiva un usuario. El administrador no puede desactivarse a sí mismo.
		/// Al desactivarlo se le avisa en tiempo real para que la WEB le cierre la sesión.
		/// </summary>
		[HttpPut("CambiarEstado")]
		public async Task<IActionResult> CambiarEstado(CambiarEstadoUsuarioRequest modelo)
		{
			using var conexion = CrearConexion();

			var parametros = new DynamicParameters();
			parametros.Add("@UsuarioId", modelo.UsuarioId);
			parametros.Add("@Activo", modelo.Activo);
			parametros.Add("@AdminId", ObtenerUsuarioId());

			var resultado = conexion.QuerySingle<ResultadoAdminUsuario>(
				"sp_AdminUsuario_CambiarEstado",
				parametros,
				commandType: CommandType.StoredProcedure);

			if (resultado.Mensaje == null && !modelo.Activo)
				await notificacion.NotificarCuentaDesactivadaAsync(modelo.UsuarioId);

			return Responder(resultado, modelo.Activo ? "El usuario se activó." : "El usuario se desactivó.");
		}

		#endregion

		#region Métodos de apoyo

		/// <summary>Crea la conexión con la base de datos del proyecto.</summary>
		private SqlConnection CrearConexion()
		{
			return new SqlConnection(
				configuration.GetConnectionString("DefaultConnection"));
		}

		private int ObtenerUsuarioId() => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

		/// <summary>404 si el usuario no existe, 422 si una regla impidió el cambio y 200 si se aplicó.</summary>
		private IActionResult Responder(ResultadoAdminUsuario resultado, string mensajeExito)
		{
			if (resultado.Mensaje == "El usuario no existe.")
				return NotFound(resultado.Mensaje);

			if (resultado.Mensaje != null)
				return UnprocessableEntity(resultado.Mensaje);

			return Ok(mensajeExito);
		}

		#endregion
	}
}
