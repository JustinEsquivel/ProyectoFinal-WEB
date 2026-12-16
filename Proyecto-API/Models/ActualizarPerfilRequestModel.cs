using System.ComponentModel.DataAnnotations;

namespace ProyectoFinal_API.Models
{
    public class ActualizarPerfilRequestModel
    {
        [Required]
        [StringLength(50)]
        public string NombreUsuario { get; set; } = string.Empty;

        [Required]
        [EmailAddress]
        [StringLength(150)]
        public string Correo { get; set; } = string.Empty;
    }
}
