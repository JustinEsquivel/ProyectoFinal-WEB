namespace ProyectoFinal_WEB.Models
{
    public class ProductoCatalogoViewModel
    {
        public int ProductoId { get; set; }
        public int CategoriaId { get; set; }
        public string Nombre { get; set; } = string.Empty;
        public string? Descripcion { get; set; }

        /// <summary>Precio de lista, sin descuento.</summary>
        public decimal Precio { get; set; }

        /// <summary>Precio que se cobra, con el descuento aplicado.</summary>
        public decimal PrecioFinal { get; set; }

        public byte PorcentajeDescuento { get; set; }
        public int Existencias { get; set; }
        public string? ImagenUrl { get; set; }
        public string CategoriaNombre { get; set; } = string.Empty;
        public decimal PromedioValoracion { get; set; }
        public int CantidadValoraciones { get; set; }
        public int UnidadesVendidas { get; set; }

        public bool TieneDescuento => PorcentajeDescuento > 0;
        public bool Agotado => Existencias <= 0;
    }
}