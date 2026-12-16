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

        /// <summary>4,7</summary>
        public static string Promedio(decimal promedio)
            => promedio.ToString("0.0", CulturaCR);
    }
}