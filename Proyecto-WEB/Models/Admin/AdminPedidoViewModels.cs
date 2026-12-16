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
	}
}