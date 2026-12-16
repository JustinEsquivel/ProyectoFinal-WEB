namespace ProyectoFinal_WEB.Models
{
    public class CategoriaCatalogoViewModel
    {
        public int CategoriaId { get; set; }
        public string Nombre { get; set; } = string.Empty;
        public string? Descripcion { get; set; }
        public string? ImagenUrl { get; set; }
        public int CantidadProductos { get; set; }
    }

    /// <summary>Números reales del inicio (api/Catalogo/Resumen).</summary>
    public class CatalogoResumenViewModel
    {
        public int CantidadProductos { get; set; }
        public int CantidadCategorias { get; set; }
        public int CantidadClientes { get; set; }
        public int DescuentoMaximo { get; set; }
        public int CantidadOfertas { get; set; }
    }
}