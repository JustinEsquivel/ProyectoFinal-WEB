namespace ProyectoFinal_API.Models
{
    /// <summary>Categoría del catálogo público, con su imagen y la cantidad de productos activos.</summary>
    public class CategoriaCatalogoResponse
    {
        public int CategoriaId { get; set; }
        public string Nombre { get; set; } = string.Empty;
        public string? Descripcion { get; set; }
        public string? ImagenUrl { get; set; }
        public int CantidadProductos { get; set; }
    }

    /// <summary>Números reales que se muestran en el inicio (resultado de sp_Catalogo_Resumen).</summary>
    public class CatalogoResumenResponse
    {
        public int CantidadProductos { get; set; }
        public int CantidadCategorias { get; set; }
        public int CantidadClientes { get; set; }
        public int DescuentoMaximo { get; set; }
        public int CantidadOfertas { get; set; }
    }
}
