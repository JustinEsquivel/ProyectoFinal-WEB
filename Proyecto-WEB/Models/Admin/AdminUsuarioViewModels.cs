using System.ComponentModel.DataAnnotations;

namespace ProyectoFinal_WEB.Models.Admin
{
	public class AdminUsuarioViewModel
	{
		public int UsuarioId { get; set; }
		public string NombreUsuario { get; set; } = string.Empty;
		public string Correo { get; set; } = string.Empty;
		public int RolId { get; set; }
		public string NombreRol { get; set; } = string.Empty;
		public DateTime FechaRegistro { get; set; }
		public bool Activo { get; set; }
	}

	public class AdminUsuarioCambioRolViewModel
	{
		[Range(1, int.MaxValue)]
		public int UsuarioId { get; set; }

		[Range(1, int.MaxValue)]
		public int RolId { get; set; }
	}

	public class AdminUsuarioCambioEstadoViewModel
	{
		[Range(1, int.MaxValue)]
		public int UsuarioId { get; set; }

		public bool Activo { get; set; }
	}
}
