using System.ComponentModel.DataAnnotations;

namespace ProyectoFinal_API.Models
{
    /// <summary>Valoración que envía el cliente desde el detalle del producto.</summary>
    public class GuardarValoracionRequestModel
    {
        [Range(1, int.MaxValue, ErrorMessage = "Seleccione un producto válido.")]
        public int ProductoId { get; set; }

        [Range(1, 5, ErrorMessage = "Seleccione de 1 a 5 estrellas.")]
        public byte Puntuacion { get; set; }

        [StringLength(250, ErrorMessage = "El comentario admite un máximo de 250 caracteres.")]
        public string? Comentario { get; set; }
    }

    /// <summary>Resultado de sp_Valoracion_ConsultarPermiso.</summary>
    public class PermisoValoracionResponse
    {
        public bool PuedeValorar { get; set; }
        public byte? Puntuacion { get; set; }
        public string? Comentario { get; set; }
    }

    /// <summary>Una valoración publicada (sp_Valoracion_ListarPorProducto).</summary>
    public class ValoracionResponse
    {
        public byte Puntuacion { get; set; }
        public string? Comentario { get; set; }
        public DateTime Fecha { get; set; }
        public string NombreUsuario { get; set; } = string.Empty;
    }
}
