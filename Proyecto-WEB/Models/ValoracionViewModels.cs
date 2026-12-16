using System.ComponentModel.DataAnnotations;

namespace ProyectoFinal_WEB.Models
{
    /// <summary>Una valoración publicada de un producto.</summary>
    public class ValoracionViewModel
    {
        public byte Puntuacion { get; set; }
        public string? Comentario { get; set; }
        public DateTime Fecha { get; set; }
        public string NombreUsuario { get; set; } = string.Empty;
    }

    /// <summary>Si el cliente puede valorar el producto y su valoración actual.</summary>
    public class PermisoValoracionViewModel
    {
        public bool PuedeValorar { get; set; }
        public byte? Puntuacion { get; set; }
        public string? Comentario { get; set; }
    }

    /// <summary>Formulario de valoración del detalle del producto.</summary>
    public class GuardarValoracionViewModel
    {
        public int ProductoId { get; set; }

        [Range(1, 5, ErrorMessage = "Seleccione de 1 a 5 estrellas.")]
        public byte Puntuacion { get; set; }

        [StringLength(250, ErrorMessage = "El comentario admite un máximo de 250 caracteres.")]
        public string? Comentario { get; set; }
    }

    /// <summary>Página de detalle: el producto, sus valoraciones y el permiso del cliente.</summary>
    public class DetalleProductoViewModel
    {
        public ProductoCatalogoViewModel Producto { get; set; } = new();
        public List<ValoracionViewModel> Valoraciones { get; set; } = new();
        public PermisoValoracionViewModel? Permiso { get; set; }
        public List<ProductoCatalogoViewModel> Relacionados { get; set; } = new();
    }
}