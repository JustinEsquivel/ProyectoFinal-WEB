namespace ProyectoFinal_API.Services
{
    /// <summary>
    /// Revisa con Gemini (IA de Google) si un texto escrito por un cliente es inapropiado.
    /// </summary>
    public interface IModeracionService
    {
        /// <summary>
        /// true si el texto es inapropiado, false si está bien, o null si no se pudo
        /// revisar (sin API key, sin internet o respuesta inesperada).
        /// </summary>
        Task<bool?> EsComentarioInapropiado(string texto);
    }
}
