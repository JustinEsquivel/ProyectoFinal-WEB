namespace ProyectoFinal_WEB.Models
{
    public class CatalogoViewModel
    {
        /// <summary>Resultado del catálogo con los filtros aplicados.</summary>
        public List<ProductoCatalogoViewModel> Productos { get; set; } = new();

        public List<CategoriaCatalogoViewModel> Categorias { get; set; } = new();

        // Carruseles del inicio (solo se muestran cuando no hay filtros)
        public List<ProductoCatalogoViewModel> Ofertas { get; set; } = new();
        public List<ProductoCatalogoViewModel> Populares { get; set; } = new();
        public List<ProductoCatalogoViewModel> Recientes { get; set; } = new();

        public CatalogoResumenViewModel Resumen { get; set; } = new();

        // Filtros
        public string? Busqueda { get; set; }
        public int? CategoriaId { get; set; }
        public bool SoloOfertas { get; set; }
        public string Orden { get; set; } = "nombre";

        public bool HayFiltros => !string.IsNullOrWhiteSpace(Busqueda) || CategoriaId.HasValue || SoloOfertas || Orden != "nombre";

        public string? CategoriaSeleccionada => Categorias.FirstOrDefault(c => c.CategoriaId == CategoriaId)?.Nombre;

        public static readonly Dictionary<string, string> Ordenes = new()
        {
            ["nombre"] = "Nombre (A-Z)",
            ["populares"] = "Más vendidos",
            ["valoracion"] = "Mejor valorados",
            ["recientes"] = "Recién llegados",
            ["precio_asc"] = "Precio: menor a mayor",
            ["precio_desc"] = "Precio: mayor a menor"
        };
    }
}