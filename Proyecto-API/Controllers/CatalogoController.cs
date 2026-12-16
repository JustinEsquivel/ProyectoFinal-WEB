using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using ProyectoFinal_API.Models;

namespace ProyectoFinal_API.Controllers
{
    /// <summary>
    /// Catálogo público (CU-06): productos con precio final, valoraciones y ventas;
    /// categorías y los números del inicio. No requiere iniciar sesión.
    /// </summary>
    [ApiController]
    [AllowAnonymous]
    [Route("api/[controller]")]
    public class CatalogoController(IConfiguration _configuration) : ControllerBase
    {
        private static readonly string[] OrdenesValidos = ["nombre", "recientes", "populares", "valoracion", "precio_asc", "precio_desc"];

        /// <summary>
        /// Productos activos. Filtros opcionales: búsqueda, categoría y solo ofertas.
        /// orden: nombre | recientes | populares | valoracion | precio_asc | precio_desc. top: cantidad máxima.
        /// </summary>
        [HttpGet]
        [Route("Productos")]
        public IActionResult Productos(string? busqueda, int? categoriaId, bool soloOfertas = false, string? orden = null, int? top = null)
        {
            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            var parametros = new DynamicParameters();
            parametros.Add("@Busqueda", busqueda);
            parametros.Add("@CategoriaId", categoriaId);
            parametros.Add("@SoloOfertas", soloOfertas);
            parametros.Add("@Orden", OrdenesValidos.Contains(orden) ? orden : "nombre");
            parametros.Add("@Top", top is > 0 ? top : null);

            return Ok(context.Query<ProductoCatalogoResponse>("sp_Producto_CatalogoListar", parametros).ToList());
        }

        /// <summary>Un producto activo del catálogo.</summary>
        [HttpGet]
        [Route("Productos/{id:int}")]
        public IActionResult Detalle(int id)
        {
            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            var parametros = new DynamicParameters();
            parametros.Add("@ProductoId", id);

            var producto = context.QuerySingleOrDefault<ProductoCatalogoResponse>("sp_Producto_CatalogoListar", parametros);

            if (producto == null)
                return NotFound("El producto no existe o ya no está disponible.");

            return Ok(producto);
        }

        /// <summary>Categorías con su imagen y la cantidad de productos activos.</summary>
        [HttpGet]
        [Route("Categorias")]
        public IActionResult Categorias()
        {
            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            return Ok(context.Query<CategoriaCatalogoResponse>("sp_Categoria_CatalogoListar").ToList());
        }

        /// <summary>Números reales del inicio: productos, categorías, clientes y ofertas.</summary>
        [HttpGet]
        [Route("Resumen")]
        public IActionResult Resumen()
        {
            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            return Ok(context.QuerySingle<CatalogoResumenResponse>("sp_Catalogo_Resumen"));
        }
    }
}
