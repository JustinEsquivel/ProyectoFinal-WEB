using System.ComponentModel.DataAnnotations;

namespace ProyectoFinal_API.Models.Admin
{
	/// <summary>Fila del listado de usuarios (sp_AdminUsuario_Listar).</summary>
	public class AdminUsuarioResponse
	{
		public int UsuarioId { get; set; }
		public string NombreUsuario { get; set; } = string.Empty;
		public string Correo { get; set; } = string.Empty;
		public int RolId { get; set; }
		public string NombreRol { get; set; } = string.Empty;
		public DateTime FechaRegistro { get; set; }
		public bool Activo { get; set; }
	}

	public class CambiarRolUsuarioRequest
	{
		[Range(1, int.MaxValue)]
		public int UsuarioId { get; set; }

		[Range(1, int.MaxValue)]
		public int RolId { get; set; }
	}

	public class CambiarEstadoUsuarioRequest
	{
		[Range(1, int.MaxValue)]
		public int UsuarioId { get; set; }

		public bool Activo { get; set; }
	}

	/// <summary>Resultado de los SP de cambio: Mensaje es null si el cambio se aplicó.</summary>
	public class ResultadoAdminUsuario
	{
		public string? Mensaje { get; set; }
	}
}
