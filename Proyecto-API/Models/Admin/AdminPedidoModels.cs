using System.ComponentModel.DataAnnotations;

namespace ProyectoFinal_API.Models.Admin
{
	public class CambiarEstadoPedidoRequest
	{
		[Range(1, int.MaxValue)]
		public int PedidoId { get; set; }

		[Range(1, 3)]
		public int EstadoActualId { get; set; }
	}

	public class ResultadoEstadoPedido
	{
		public int? UsuarioId { get; set; }

		public int? EstadoPedidoId { get; set; }

		public string? Mensaje { get; set; }
	}
}