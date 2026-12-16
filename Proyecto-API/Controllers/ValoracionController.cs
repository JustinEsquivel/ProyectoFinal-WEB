using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using ProyectoFinal_API.Models;
using System.Security.Claims;

namespace ProyectoFinal_API.Controllers
{
    /// <summary>
    /// Valoraciones de productos (1 a 5 estrellas). Cualquiera puede verlas; solo el cliente
    /// que recibió el producto en un pedido "Entregado" puede valorarlo.
    /// </summary>
    [ApiController]
    [Route("api/[controller]")]
    public class ValoracionController(IConfiguration _configuration) : ControllerBase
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

        /// <summary>Crea o actualiza la valoración del cliente. Responde 422 si no la puede guardar.</summary>
        [HttpPost]
        [Authorize(Roles = "Cliente")]
        [Route("Guardar")]
        public IActionResult Guardar(GuardarValoracionRequestModel model)
        {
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
