using System.ComponentModel.DataAnnotations;

namespace ProyectoFinal_WEB.Models.Pedidos
{
    /// <summary>
    /// Pantalla «Confirmar pedido» (CU-08): resumen del carrito y fecha de retiro.
    /// </summary>
    public class ConfirmarPedidoViewModel
    {
        /// <summary>Días hacia adelante que se permiten para retirar (regla de negocio de CU-08).</summary>
        public const int DiasMaximosRetiro = 7;

        [Required(ErrorMessage = "Seleccione la fecha de retiro.")]
        [DataType(DataType.Date)]
        [Display(Name = "Fecha de retiro")]
        public DateTime? FechaRetiro { get; set; }

        public List<CarritoProductoViewModel> Productos { get; set; } = [];

        public decimal Total => Productos.Sum(producto => producto.Subtotal);

        /// <summary>Hora (0-23) en que cierra el supermercado. La asigna el controlador desde Variables:HoraCierre.</summary>
        public int HoraCierre { get; set; } = 20;

        /// <summary>Indica si ya pasó la hora de cierre de hoy: en ese caso el retiro es a partir de mañana.</summary>
        public bool YaCerro => DateTime.Now.Hour >= HoraCierre;

        public DateTime FechaMinima => YaCerro ? DateTime.Today.AddDays(1) : DateTime.Today;

        public DateTime FechaMaxima => DateTime.Today.AddDays(DiasMaximosRetiro);

        /// <summary>Hora de cierre en formato de 12 horas, por ejemplo "8:00 p. m.".</summary>
        public string HoraCierreTexto => DateTime.Today.AddHours(HoraCierre).ToString("h:mm tt", new System.Globalization.CultureInfo("es-CR"));
    }

    /// <summary>Respuesta de api/Pedido/Confirmar.</summary>
    public class ConfirmarPedidoResponse
    {
        public int PedidoId { get; set; }
        public bool CorreoEnviado { get; set; }
    }

    /// <summary>Encabezado de un pedido.</summary>
    public class PedidoViewModel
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

        /// <summary>Fecha y hora de la entrega (solo en estado "Entregado").</summary>
        public DateTime? FechaEntrega { get; set; }

        /// <summary>Motivo registrado cuando se entregó antes de la fecha de retiro (CU-12).</summary>
        public string? JustificacionEntrega { get; set; }
    }

    /// <summary>Línea del detalle de un pedido, con el precio guardado al confirmar.</summary>
    public class PedidoLineaViewModel
    {
        public int ProductoId { get; set; }
        public string Nombre { get; set; } = string.Empty;
        public string? ImagenUrl { get; set; }
        public int Cantidad { get; set; }
        public decimal PrecioUnitario { get; set; }
        public decimal Subtotal { get; set; }
    }

    /// <summary>
    /// Pedido completo (respuesta de api/Pedido/Detalle/{id}).
    /// Sirve para la confirmación (CU-08), Mis pedidos (CU-09) y el detalle del administrador (CU-12).
    /// </summary>
    public class PedidoDetalleViewModel
    {
        public PedidoViewModel Pedido { get; set; } = new();
        public List<PedidoLineaViewModel> Lineas { get; set; } = [];
    }
}
