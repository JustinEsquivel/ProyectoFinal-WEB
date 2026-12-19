using System.Text;
using System.Text.Json;

namespace ProyectoFinal_API.Services
{
    /// <summary>
    /// Moderación de comentarios con la API de Gemini (generateContent), igual que en clase.
    /// La API key va en appsettings.Local.json (Gemini:ApiKey), que no se sube al repositorio.
    /// </summary>
    public class ModeracionService(IConfiguration _configuration, HttpClient _httpClient) : IModeracionService
    {
        private const string Instrucciones =
            "Eres el moderador de reseñas de SúperTico, un supermercado en línea de Costa Rica. " +
            "Conoces el español costarricense y sus regionalismos. " +
            "Responde ÚNICAMENTE con 'true' si la reseña contiene insultos, groserías, amenazas, acoso, " +
            "contenido sexual, discurso de odio o datos personales (teléfonos, correos, direcciones), " +
            "incluida jerga costarricense ofensiva usada como insulto. " +
            "Una crítica negativa pero respetuosa del producto (por ejemplo 'llegó golpeado' o 'no me gustó el sabor') es apropiada. " +
            "Responde 'false' si la reseña es apropiada. Nada más.";

        public async Task<bool?> EsComentarioInapropiado(string texto)
        {
            var apiKey = _configuration.GetValue<string>("Gemini:ApiKey");
            var modelo = _configuration.GetValue<string>("Gemini:Modelo") ?? "gemini-3.5-flash-lite";

            if (string.IsNullOrWhiteSpace(apiKey))
                return null;

            var cuerpo = new StringContent(
                JsonSerializer.Serialize(new
                {
                    systemInstruction = new { parts = new[] { new { text = Instrucciones } } },
                    contents = new[] { new { parts = new[] { new { text = $"Reseña: {texto}" } } } },
                    generationConfig = new { temperature = 0, topK = 1, maxOutputTokens = 5 }
                }),
                Encoding.UTF8,
                "application/json");

            using var solicitud = new HttpRequestMessage(HttpMethod.Post,
                $"https://generativelanguage.googleapis.com/v1beta/models/{modelo}:generateContent")
            {
                Content = cuerpo
            };
            // La key va en el encabezado y no en la URL, para que no quede en bitácoras de URLs
            solicitud.Headers.Add("x-goog-api-key", apiKey);

            try
            {
                using var respuesta = await _httpClient.SendAsync(solicitud);

                if (!respuesta.IsSuccessStatusCode)
                    return null;

                using var documento = JsonDocument.Parse(await respuesta.Content.ReadAsStringAsync());
                var raiz = documento.RootElement;

                // Si los filtros de seguridad de Gemini bloquean la reseña, es inapropiada
                if (raiz.TryGetProperty("promptFeedback", out var retro) && retro.TryGetProperty("blockReason", out _))
                    return true;

                if (!raiz.TryGetProperty("candidates", out var candidatos) || candidatos.GetArrayLength() == 0)
                    return null;

                var candidato = candidatos[0];

                if (candidato.TryGetProperty("finishReason", out var fin) && fin.GetString() == "SAFETY")
                    return true;

                if (!candidato.TryGetProperty("content", out var contenido)
                    || !contenido.TryGetProperty("parts", out var partes)
                    || partes.GetArrayLength() == 0)
                    return null;

                var resultado = partes[0].GetProperty("text").GetString()?.Trim().ToLowerInvariant() ?? string.Empty;

                if (resultado.Contains("true")) return true;
                if (resultado.Contains("false")) return false;

                return null;
            }
            catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException or JsonException)
            {
                // Sin internet, tiempo agotado o respuesta con otro formato: no se pudo revisar
                return null;
            }
        }
    }
}
