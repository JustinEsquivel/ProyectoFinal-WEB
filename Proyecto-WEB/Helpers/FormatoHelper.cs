using System.Globalization;

namespace ProyectoFinal_WEB.Helpers
{
    /// <summary>Formatos de Costa Rica para mostrar precios y fechas en las vistas.</summary>
    public static class FormatoHelper
    {
        private static readonly CultureInfo CulturaCR = CultureInfo.GetCultureInfo("es-CR");

        /// <summary>₡1 250 (sin decimales si el monto es exacto; si no, ₡1 250,50).</summary>
        public static string Colones(decimal monto)
            => "₡" + monto.ToString(monto % 1 == 0 ? "N0" : "N2", CulturaCR);

        /// <summary>15 de diciembre de 2026</summary>
        public static string FechaLarga(DateTime fecha)
            => fecha.ToString("d 'de' MMMM 'de' yyyy", CulturaCR);

        /// <summary>vie. 18 dic. 2026</summary>
        public static string FechaCorta(DateTime fecha)
            => fecha.ToString("ddd d MMM yyyy", CulturaCR);

        /// <summary>17 dic. 2026, 9:42 p. m.</summary>
        public static string FechaHora(DateTime fecha)
            => fecha.ToString("d MMM yyyy, h:mm tt", CulturaCR);

        /// <summary>4,7</summary>
        public static string Promedio(decimal promedio)
            => promedio.ToString("0.0", CulturaCR);

        /// <summary>Iniciales para el avatar: "Cliente de Prueba" → "CP".</summary>
        public static string Iniciales(string? nombre)
        {
            var palabras = (nombre ?? string.Empty)
                .Split(' ', StringSplitOptions.RemoveEmptyEntries)
                .Where(p => p.Length > 2)
                .ToList();

            if (palabras.Count == 0)
                return "?";

            var iniciales = palabras.Count == 1
                ? palabras[0][..1]
                : palabras[0][..1] + palabras[^1][..1];

            return iniciales.ToUpperInvariant();
        }

        #region Estados del pedido

        /// <summary>Clase CSS del color del estado (supertico.css). Ids fijos del script 01.</summary>
        public static string ClaseEstado(int estadoPedidoId) => estadoPedidoId switch
        {
            1 => "estado-pendiente",
            2 => "estado-preparacion",
            3 => "estado-listo",
            4 => "estado-entregado",
            _ => "estado-cancelado"
        };

        /// <summary>Ícono de Bootstrap Icons del estado.</summary>
        public static string IconoEstado(int estadoPedidoId) => estadoPedidoId switch
        {
            1 => "hourglass-split",
            2 => "basket",
            3 => "bag-check",
            4 => "check2-circle",
            _ => "x-circle"
        };

        /// <summary>
        /// Aviso de la fecha de retiro de un pedido abierto: "Hoy", "Mañana" o "Atrasado".
        /// Devuelve null si no aplica (pedido entregado/cancelado o retiro en otra fecha).
        /// </summary>
        public static (string Texto, string Clase)? AvisoRetiro(DateTime? fechaRetiro, int estadoPedidoId)
        {
            if (fechaRetiro == null || estadoPedidoId > 3)
                return null;

            return (fechaRetiro.Value.Date - DateTime.Today).Days switch
            {
                < 0 => ("Atrasado", "aviso-atrasado"),
                0 => ("Hoy", "aviso-hoy"),
                1 => ("Mañana", "aviso-manana"),
                _ => null
            };
        }

        #endregion
    }
}