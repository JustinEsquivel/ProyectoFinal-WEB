using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using ProyectoFinal_API.Models;
using ProyectoFinal_API.Models.Admin;
using ProyectoFinal_API.Services;
using System.Data;
using System.Net;

namespace ProyectoFinal_API.Controllers
{
	/// <summary>Gestiona los pedidos desde el panel administrativo.</summary>
	[ApiController]
	[Authorize(Roles = "Administrador")]
	[Route("api/[controller]")]
	public class AdminPedidoController(
		IConfiguration configuration,
		ICorreoService correo,
		IBitacoraService bitacora,
		INotificacionService notificacion) : ControllerBase
	{
		#region Consultar pedidos

		/// <summary>Consulta los pedidos por estado y fecha de creación.</summary>
		[HttpGet("Listar")]
		public IActionResult Listar(
			int? estadoPedidoId,
			DateTime? desde,
			DateTime? hasta)
		{
			if (estadoPedidoId.HasValue &&
				(estadoPedidoId.Value < 1 || estadoPedidoId.Value > 5))
			{
				return BadRequest("Seleccione un estado válido.");
			}

			if (desde.HasValue && hasta.HasValue &&
				desde.Value.Date > hasta.Value.Date)
			{
				return BadRequest(
					"La fecha inicial no puede ser mayor que la fecha final.");
			}

			using var conexion = CrearConexion();

			var parametros = new DynamicParameters();
			parametros.Add("@EstadoPedidoId", estadoPedidoId);
			parametros.Add("@Desde", desde?.Date, DbType.Date);
			parametros.Add("@Hasta", hasta?.Date, DbType.Date);

			var pedidos = conexion.Query<PedidoResponse>(
				"sp_AdminPedido_Listar",
				parametros,
				commandType: CommandType.StoredProcedure);

			return Ok(pedidos);
		}

		/// <summary>Consulta el encabezado y los productos de un pedido.</summary>
		[HttpGet("Detalle/{id:int:min(1)}")]
		public IActionResult Detalle(int id)
		{
			var detalle = ConsultarDetalle(id);

			if (detalle == null)
				return NotFound("El pedido no existe.");

			return Ok(detalle);
		}

		#endregion

		#region Actualizar pedidos

		/// <summary>Avanza el pedido al siguiente estado permitido.</summary>
		[HttpPut("CambiarEstado")]
		public async Task<IActionResult> CambiarEstado(
			CambiarEstadoPedidoRequest modelo)
		{
			using var conexion = CrearConexion();

			var parametros = new DynamicParameters();
			parametros.Add("@PedidoId", modelo.PedidoId);
			parametros.Add("@EstadoActualId", modelo.EstadoActualId);
			parametros.Add("@Justificacion", modelo.Justificacion);
			parametros.Add("@HoraCierre", configuration.GetValue<int?>("Pedidos:HoraCierre") ?? 20);

			var resultado = conexion.QuerySingle<ResultadoEstadoPedido>(
				"sp_AdminPedido_CambiarEstado",
				parametros,
				commandType: CommandType.StoredProcedure);

			if (resultado.Mensaje == "El pedido no existe.")
				return NotFound(resultado.Mensaje);

			if (resultado.Mensaje != null)
				return UnprocessableEntity(resultado.Mensaje);

			var detalle = ConsultarDetalle(modelo.PedidoId)!;

			await notificacion.NotificarCambioEstadoAsync(
				detalle.Pedido.UsuarioId,
				detalle.Pedido.PedidoId,
				detalle.Pedido.Estado);

			// El cambio ya quedó guardado: si el correo falla, se registra
			// en la bitácora y se avisa al administrador, sin devolver error.
			var correoEnviado = resultado.EstadoPedidoId != 3 ||
				EnviarCorreoRetiro(detalle);

			return Ok(new
			{
				mensaje = correoEnviado
					? "El estado del pedido se actualizó."
					: "El estado del pedido se actualizó, pero no se pudo enviar el correo al cliente.",
				correoEnviado,
				pedido = detalle.Pedido
			});
		}

		#endregion

		#region Métodos de apoyo

		/// <summary>Crea la conexión con la base de datos del proyecto.</summary>
		private SqlConnection CrearConexion()
		{
			return new SqlConnection(
				configuration.GetConnectionString("DefaultConnection"));
		}

		/// <summary>Consulta el detalle utilizando el procedimiento compartido.</summary>
		private PedidoDetalleResponse? ConsultarDetalle(int id)
		{
			using var conexion = CrearConexion();

			var parametros = new DynamicParameters();
			parametros.Add("@PedidoId", id);
			parametros.Add("@UsuarioId", null, DbType.Int32);

			using var resultados = conexion.QueryMultiple(
				"sp_Pedido_ConsultarDetalle",
				parametros,
				commandType: CommandType.StoredProcedure);

			var pedido = resultados.ReadFirstOrDefault<PedidoResponse>();

			if (pedido == null)
				return null;

			return new PedidoDetalleResponse
			{
				Pedido = pedido,
				Lineas = resultados.Read<PedidoLineaResponse>().ToList()
			};
		}

		/// <summary>
		/// Informa al cliente que su pedido está listo para retirar.
		/// Devuelve false si el correo no se pudo enviar (el error queda en la bitácora).
		/// </summary>
		private bool EnviarCorreoRetiro(PedidoDetalleResponse detalle)
		{
			try
			{
				EnviarCorreo(detalle);
				return true;
			}
			catch (Exception ex)
			{
				bitacora.RegistrarError(
					"API",
					HttpContext.Request.Path,
					"No se pudo enviar el correo de retiro del pedido #" +
						detalle.Pedido.PedidoId + ": " + ex.Message,
					ex.ToString(),
					detalle.Pedido.UsuarioId);

				return false;
			}
		}

		/// <summary>Arma y envía el correo de pedido listo para retiro.</summary>
		private void EnviarCorreo(PedidoDetalleResponse detalle)
		{
			var nombre = WebUtility.HtmlEncode(
				detalle.Pedido.NombreUsuario);

			var fecha = detalle.Pedido.FechaRetiro?
				.ToString("dd/MM/yyyy") ?? "Sin fecha";

			var cuerpo = $"""
                <h2>Su pedido está listo para retiro</h2>
                <p>Hola, {nombre}.</p>
                <p>El pedido #{detalle.Pedido.PedidoId}
                está listo para retirar en Súper Tico.</p>
                <p>Fecha de retiro: {fecha}.</p>
                <p>Gracias por su compra.</p>
                """;

			correo.EnviarCorreo(
				detalle.Pedido.Correo,
				$"Pedido #{detalle.Pedido.PedidoId} listo para retiro",
				cuerpo);
		}

		#endregion
	}
}