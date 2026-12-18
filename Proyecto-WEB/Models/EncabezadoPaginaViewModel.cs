namespace ProyectoFinal_WEB.Models
{
    /// <summary>
    /// Datos del encabezado de las pantallas internas (parcial _EncabezadoPagina).
    /// Uso: &lt;partial name="_EncabezadoPagina" model="new EncabezadoPaginaViewModel { ... }" /&gt;
    /// </summary>
    public class EncabezadoPaginaViewModel
    {
        public string Titulo { get; set; } = string.Empty;

        public string? Descripcion { get; set; }

        /// <summary>Ícono de Bootstrap Icons sin el prefijo "bi-" (por ejemplo "box-seam").</summary>
        public string Icono { get; set; } = "basket";

        /// <summary>Texto pequeño sobre el título (por ejemplo "Administración").</summary>
        public string? Etiqueta { get; set; }

        /// <summary>Ruta de navegación entre "Inicio" y la página actual.</summary>
        public List<EnlaceEncabezado> Migas { get; set; } = [];

        /// <summary>Botones a la derecha del encabezado.</summary>
        public List<EnlaceEncabezado> Acciones { get; set; } = [];
    }

    /// <summary>Enlace de la ruta de navegación o botón de acción del encabezado.</summary>
    public class EnlaceEncabezado
    {
        public EnlaceEncabezado(string texto, string? url, string? icono = null, bool principal = false)
        {
            Texto = texto;
            Url = url;
            Icono = icono;
            Principal = principal;
        }

        public string Texto { get; }

        public string? Url { get; }

        public string? Icono { get; }

        /// <summary>Botón verde (acción principal) en lugar del botón blanco.</summary>
        public bool Principal { get; }
    }
}
