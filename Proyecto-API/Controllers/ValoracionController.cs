using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using ProyectoFinal_API.Models;
using ProyectoFinal_API.Services;
using System.Security.Claims;

namespace ProyectoFinal_API.Controllers
{
    /// <summary>
    /// Valoraciones de productos (1 a 5 estrellas). Cualquiera puede verlas; solo el cliente
    /// que recibió el producto en un pedido "Entregado" puede valorarlo.
    /// </summary>
    [ApiController]
    [Route("api/[controller]")]
    public class ValoracionController(
        IConfiguration _configuration,
        IModeracionService _moderacion,
        IBitacoraService _bitacora) : ControllerBase
    {
        /// <summary>Últimas valoraciones de un producto, con el nombre de quien la hizo.</summary>
        [HttpGet]
        [AllowAnonymous]
        [Route("Producto/{productoId:int}")]
        public IActionResult Producto(int productoId)
        {
            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            var parametros = new DynamicParameters();
            parametros.Add("@ProductoId", productoId);

            return Ok(context.Query<ValoracionResponse>("sp_Valoracion_ListarPorProducto", parametros).ToList());
        }

        /// <summary>Indica si el cliente puede valorar el producto y, si ya lo valoró, su valoración actual.</summary>
        [HttpGet]
        [Authorize(Roles = "Cliente")]
        [Route("Permiso/{productoId:int}")]
        public IActionResult Permiso(int productoId)
        {
            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            var parametros = new DynamicParameters();
            parametros.Add("@UsuarioId", ObtenerUsuarioId());
            parametros.Add("@ProductoId", productoId);

            return Ok(context.QuerySingle<PermisoValoracionResponse>("sp_Valoracion_ConsultarPermiso", parametros));
        }

        /// <summary>
        /// Crea o actualiza la valoración del cliente. Antes de guardar, Gemini revisa que el
        /// comentario sea apropiado. Responde 422 si no la puede guardar.
        /// </summary>
        [HttpPost]
        [Authorize(Roles = "Cliente")]
        [Route("Guardar")]
        public async Task<IActionResult> Guardar(GuardarValoracionRequestModel model)
        {
            if (!string.IsNullOrWhiteSpace(model.Comentario))
            {
                var inapropiado = await _moderacion.EsComentarioInapropiado(model.Comentario);

                if (inapropiado == true)
                    return UnprocessableEntity("Su comentario no se publicó porque incumple las normas de la comunidad (insultos, groserías o datos personales). Puede reescribirlo y volver a intentarlo.");

                // Si Gemini no respondió, la reseña se guarda igual y queda constancia en la bitácora
                if (inapropiado is null)
                    _bitacora.RegistrarError("API", HttpContext.Request.Path,
                        "No se pudo revisar el comentario con Gemini; se guardó sin moderar.",
                        "Revise Gemini:ApiKey en appsettings.Local.json o la conexión a internet.",
                        ObtenerUsuarioId());
            }

            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            var parametros = new DynamicParameters();
            parametros.Add("@UsuarioId", ObtenerUsuarioId());
            parametros.Add("@ProductoId", model.ProductoId);
            parametros.Add("@Puntuacion", model.Puntuacion);
            parametros.Add("@Comentario", model.Comentario);

            var mensaje = context.QuerySingle<string?>("sp_Valoracion_Guardar", parametros);

            if (mensaje != null)
                return UnprocessableEntity(mensaje);

            return Ok("¡Gracias! Su valoración quedó guardada.");
        }

        private int ObtenerUsuarioId() => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
    }
}
