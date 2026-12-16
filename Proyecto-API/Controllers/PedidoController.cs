using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using ProyectoFinal_API.Models;
using ProyectoFinal_API.Services;
using System.Globalization;
using System.Net;
using System.Security.Claims;
using System.Text;

namespace ProyectoFinal_API.Controllers
{
    /// <summary>
    /// Pedidos para retiro: confirmar (CU-08) y las operaciones compartidas con
    /// Mis pedidos (CU-09) y Gestionar pedidos (CU-12): detalle, cancelar y contador de pendientes.
    /// </summary>
    [ApiController]
    [Authorize]
    [Route("api/[controller]")]
    public class PedidoController(IConfiguration _configuration, ICorreoService _correo, IBitacoraService _bitacora, INotificacionService _notificacion) : ControllerBase
    {
        private static readonly CultureInfo CulturaCR = new("es-CR");

        #region Confirmar Pedido (CU-08)

        /// <summary>
        /// Convierte el carrito del cliente en un pedido "Pendiente". La validación de existencias,
        /// el descuento y el vaciado del carrito ocurren en una sola transacción dentro del SP.
        /// Después envía el correo de confirmación y avisa a los administradores en tiempo real.
        /// </summary>
        [HttpPost]
        [Route("Confirmar")]
        [Authorize(Roles = "Cliente")]
        public async Task<IActionResult> Confirmar(ConfirmarPedidoRequestModel model)
        {
            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            var parametros = new DynamicParameters();
            parametros.Add("@UsuarioId", ObtenerUsuarioId());
            parametros.Add("@FechaRetiro", model.FechaRetiro!.Value.Date);
            parametros.Add("@HoraCierre", _configuration.GetValue<int?>("Pedidos:HoraCierre") ?? 20);

            var resultado = context.QuerySingle<ResultadoConfirmacion>("sp_Pedido_Confirmar", parametros);

            if (resultado.PedidoId <= 0)
                return UnprocessableEntity(resultado.Mensaje);

            var detalle = ConsultarDetalle(resultado.PedidoId, ObtenerUsuarioId())!;
            var correoEnviado = EnviarCorreoConfirmacion(detalle);

            await _notificacion.NotificarNuevoPedidoAsync(detalle.Pedido.PedidoId, detalle.Pedido.NombreUsuario, detalle.Pedido.Total);

            return Ok(new ConfirmarPedidoResponse { PedidoId = resultado.PedidoId, CorreoEnviado = correoEnviado });
        }

        /// <summary>
        /// Envía el correo con el número, el detalle, el total y la fecha de retiro.
        /// Si falla, el pedido se mantiene y el error queda en BitacoraError (CU-08, flujo 8a).
        /// </summary>
        private bool EnviarCorreoConfirmacion(PedidoDetalleResponse detalle)
        {
            try
            {
                var lineas = new StringBuilder();
                foreach (var linea in detalle.Lineas)
                {
                    lineas.Append("<tr style=\"border-bottom:1px solid #eeeeee;\">")
                          .Append($"<td>{WebUtility.HtmlEncode(linea.Nombre)}</td>")
                          .Append($"<td align=\"center\">{linea.Cantidad}</td>")
                          .Append($"<td align=\"right\">{FormatoColones(linea.PrecioUnitario)}</td>")
                          .Append($"<td align=\"right\">{FormatoColones(linea.Subtotal)}</td>")
                          .Append("</tr>");
                }

                var html = System.IO.File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "Template", "ConfirmacionPedido.html"))
                    .Replace("{{NOMBRE}}", WebUtility.HtmlEncode(detalle.Pedido.NombreUsuario))
                    .Replace("{{PEDIDO}}", detalle.Pedido.PedidoId.ToString())
                    .Replace("{{FECHA_RETIRO}}", detalle.Pedido.FechaRetiro?.ToString("dddd d 'de' MMMM", CulturaCR) ?? string.Empty)
                    .Replace("{{LINEAS}}", lineas.ToString())
                    .Replace("{{TOTAL}}", FormatoColones(detalle.Pedido.Total));

                _correo.EnviarCorreo(detalle.Pedido.Correo, $"Pedido #{detalle.Pedido.PedidoId} confirmado - Súper Tico", html);
                return true;
            }
            catch (Exception ex)
            {
                _bitacora.RegistrarError("API", HttpContext.Request.Path, "No se pudo enviar el correo del pedido #" + detalle.Pedido.PedidoId + ": " + ex.Message, ex.ToString(), detalle.Pedido.UsuarioId);
                return false;
            }
        }

        #endregion

        #region Detalle del Pedido (CU-08, CU-09 y CU-12)

        /// <summary>
        /// Devuelve el encabezado y las líneas de un pedido.
        /// El cliente solo puede ver sus pedidos; el administrador puede ver cualquiera.
        /// </summary>
        [HttpGet]
        [Route("Detalle/{pedidoId:int}")]
        public IActionResult Detalle(int pedidoId)
        {
            var detalle = ConsultarDetalle(pedidoId, EsAdministrador() ? null : ObtenerUsuarioId());

            if (detalle == null)
                return NotFound("El pedido no existe.");

            return Ok(detalle);
        }

        /// <summary>Ejecuta sp_Pedido_ConsultarDetalle y arma el pedido con sus líneas. Devuelve null si no existe.</summary>
        private PedidoDetalleResponse? ConsultarDetalle(int pedidoId, int? usuarioId)
        {
            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            var parametros = new DynamicParameters();
            parametros.Add("@PedidoId", pedidoId);
            parametros.Add("@UsuarioId", usuarioId);

            using var resultados = context.QueryMultiple("sp_Pedido_ConsultarDetalle", parametros);

            var pedido = resultados.ReadFirstOrDefault<PedidoResponse>();
            if (pedido == null)
                return null;

            return new PedidoDetalleResponse
            {
                Pedido = pedido,
                Lineas = resultados.Read<PedidoLineaResponse>().ToList()
            };
        }

        #endregion

        #region Cancelar Pedido (CU-09 y CU-12)

        /// <summary>
        /// Cancela el pedido y devuelve las existencias.
        /// Cliente: solo sus pedidos "Pendiente". Administrador: cualquiera que no esté entregado ni cancelado.
        /// Avisa en tiempo real a la otra parte (administradores o cliente).
        /// </summary>
        [HttpPut]
        [Route("Cancelar/{pedidoId:int}")]
        public async Task<IActionResult> Cancelar(int pedidoId)
        {
            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            var esAdministrador = EsAdministrador();

            var parametros = new DynamicParameters();
            parametros.Add("@PedidoId", pedidoId);
            parametros.Add("@UsuarioId", esAdministrador ? null : ObtenerUsuarioId());

            var resultado = context.QuerySingle<ResultadoCancelacion>("sp_Pedido_Cancelar", parametros);

            if (resultado.Mensaje != null)
                return UnprocessableEntity(resultado.Mensaje);

            if (esAdministrador)
                await _notificacion.NotificarCambioEstadoAsync(resultado.UsuarioId!.Value, pedidoId, "Cancelado");
            else
                await _notificacion.NotificarCancelacionClienteAsync(pedidoId, User.FindFirstValue(ClaimTypes.Name) ?? string.Empty);

            return Ok("El pedido se canceló y las existencias se devolvieron al inventario.");
        }

        #endregion

        #region Contador de Pendientes (Administrador)

        /// <summary>Cantidad de pedidos "Pendiente", para el contador del menú del administrador.</summary>
        [HttpGet]
        [Route("ContarPendientes")]
        [Authorize(Roles = "Administrador")]
        public IActionResult ContarPendientes()
        {
            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            return Ok(context.QuerySingle<int>("sp_Pedido_ContarPendientes"));
        }

        #endregion

        private int ObtenerUsuarioId() => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

        private bool EsAdministrador() => User.IsInRole("Administrador");

        private static string FormatoColones(decimal monto) => "₡" + monto.ToString("N2", CulturaCR);
    }
}
