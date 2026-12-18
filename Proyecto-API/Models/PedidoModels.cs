using System.ComponentModel.DataAnnotations;

namespace ProyectoFinal_API.Models
{
    /// <summary>
    /// Datos que envía la WEB para confirmar el carrito como pedido (CU-08).
    /// </summary>
    public class ConfirmarPedidoRequestModel
    {
        [Required(ErrorMessage = "La fecha de retiro es obligatoria.")]
        public DateTime? FechaRetiro { get; set; }
    }

    /// <summary>
    /// Respuesta de la API al confirmar un pedido.
    /// CorreoEnviado = false cuando el pedido se creó pero el correo falló (CU-08, flujo 8a).
    /// </summary>
    public class ConfirmarPedidoResponse
    {
        public int PedidoId { get; set; }
        public bool CorreoEnviado { get; set; }
    }

    /// <summary>Resultado de sp_Pedido_Confirmar.</summary>
    public class ResultadoConfirmacion
    {
        public int PedidoId { get; set; }
        public string? Mensaje { get; set; }
    }

    /// <summary>Resultado de sp_Pedido_Cancelar.</summary>
    public class ResultadoCancelacion
    {
        public int? UsuarioId { get; set; }
        public string? Mensaje { get; set; }
    }

    /// <summary>
    /// Encabezado de un pedido (primer resultado de sp_Pedido_ConsultarDetalle).
    /// </summary>
    public class PedidoResponse
    {
        public int PedidoId { get; set; }
        public int UsuarioId { get; set; }
        public string NombreUsuario { get; set; } = string.Empty;
        public string Correo { get; set; } = string.Empty;
        public int EstadoPedidoId { get; set; }
        public string Estado { get; set; } = string.Empty;
        public DateTime FechaPedido { get; set; }
        public DateTime? FechaRetiro { get; set; }
        public decimal Total { get; set; }

        /// <summary>Fecha y hora en que se entregó (solo en estado "Entregado").</summary>
        public DateTime? FechaEntrega { get; set; }

        /// <summary>Motivo registrado cuando se entregó antes de la fecha de retiro.</summary>
        public string? JustificacionEntrega { get; set; }
    }

    /// <summary>
    /// Línea del detalle de un pedido (segundo resultado de sp_Pedido_ConsultarDetalle).
    /// </summary>
    public class PedidoLineaResponse
    {
        public int ProductoId { get; set; }
        public string Nombre { get; set; } = string.Empty;
        public string? ImagenUrl { get; set; }
        public int Cantidad { get; set; }
        public decimal PrecioUnitario { get; set; }
        public decimal Subtotal { get; set; }
    }

    /// <summary>
    /// Pedido completo: encabezado y líneas. Lo devuelve api/Pedido/Detalle/{id}.
    /// </summary>
    public class PedidoDetalleResponse
    {
        public PedidoResponse Pedido { get; set; } = new();
        public List<PedidoLineaResponse> Lineas { get; set; } = [];
    }
}
