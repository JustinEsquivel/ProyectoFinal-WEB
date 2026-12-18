using System.ComponentModel.DataAnnotations;
using ProyectoFinal_WEB.Models.Pedidos;

namespace ProyectoFinal_WEB.Models.Admin
{
	public class AdminPedidoListadoViewModel
	{
		public int? EstadoPedidoId { get; set; }

		public DateTime? Desde { get; set; }

		public DateTime? Hasta { get; set; }

		public List<PedidoViewModel> Pedidos { get; set; } = [];
	}

	public class AdminPedidoCambioViewModel
	{
		[Range(1, int.MaxValue)]
		public int PedidoId { get; set; }

		[Range(1, 3)]
		public int EstadoActualId { get; set; }

		/// <summary>Motivo para entregar antes de la fecha de retiro (lo exige el SP en ese caso).</summary>
		[StringLength(250, ErrorMessage = "La justificación no puede superar los 250 caracteres.")]
		public string? Justificacion { get; set; }
	}

	/// <summary>Respuesta de la API al cambiar el estado de un pedido.</summary>
	public class AdminPedidoCambioResultado
	{
		public string? Mensaje { get; set; }

		public bool CorreoEnviado { get; set; } = true;
	}
}