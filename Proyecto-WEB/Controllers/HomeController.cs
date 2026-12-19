using System.Net;
using Microsoft.AspNetCore.Mvc;
using ProyectoFinal_WEB.Filtros;
using ProyectoFinal_WEB.Helpers;
using ProyectoFinal_WEB.Models;

namespace ProyectoFinal_WEB.Controllers
{
    /// <summary>
    /// Inicio y catálogo público (CU-06): carruseles de ofertas, populares y recientes,
    /// filtros por búsqueda, categoría, ofertas y orden; detalle del producto con valoraciones.
    /// </summary>
    public class HomeController(
        HttpClient httpClient,
        IConfiguration configuration) : Controller
    {
        private const int ProductosPorCarrusel = 10;

        #region Catálogo

        /// <summary>Muestra el catálogo o los resultados de la búsqueda.</summary>
        public async Task<IActionResult> Index(
            string? busqueda,
            int? categoriaId,
            bool ofertas = false,
            string? orden = null)
        {
            var modelo = new CatalogoViewModel
            {
                Busqueda = busqueda?.Trim(),
                CategoriaId = categoriaId,
                SoloOfertas = ofertas,
                Orden = orden != null && CatalogoViewModel.Ordenes.ContainsKey(orden) ? orden : "nombre"
            };

            modelo.Productos = await ObtenerProductos(modelo.Busqueda, modelo.CategoriaId, modelo.SoloOfertas, modelo.Orden);

            if (Request.Headers["X-Requested-With"] == "XMLHttpRequest")
                return PartialView("_Resultados", modelo);

            modelo.Categorias = await Obtener<List<CategoriaCatalogoViewModel>>("Catalogo/Categorias") ?? new();

            // Sin filtros se muestra la portada completa con los carruseles
            if (!modelo.HayFiltros)
            {
                modelo.Resumen = await Obtener<CatalogoResumenViewModel>("Catalogo/Resumen") ?? new();
                modelo.Ofertas = await ObtenerProductos(soloOfertas: true, orden: "precio_asc", top: ProductosPorCarrusel);
                modelo.Populares = await ObtenerProductos(orden: "populares", top: ProductosPorCarrusel);
                modelo.Recientes = await ObtenerProductos(orden: "recientes", top: ProductosPorCarrusel);
            }

            return View(modelo);
        }

        #endregion

        public async Task<IActionResult> Detalle(int id)
        {
            using var respuesta = await httpClient.GetAsync(UrlApi("Catalogo/Productos/" + id));

            if (respuesta.StatusCode == HttpStatusCode.NotFound)
                return NotFound();

            respuesta.EnsureSuccessStatusCode();

            var producto = await respuesta.Content.ReadFromJsonAsync<ProductoCatalogoViewModel>();

            if (producto == null)
                return NotFound();

            var modelo = new DetalleProductoViewModel
            {
                Producto = producto,
                Valoraciones = await Obtener<List<ValoracionViewModel>>("Valoracion/Producto/" + id) ?? new(),
                Relacionados = (await ObtenerProductos(categoriaId: producto.CategoriaId, orden: "populares", top: 7))
                    .Where(p => p.ProductoId != id).Take(6).ToList()
            };

            // Solo un cliente con sesión puede valorar (si recibió el producto)
            if (HttpContext.Session.EstaAutenticado() && HttpContext.Session.GetString(SesionHelper.Rol) == SesionHelper.RolCliente)
            {
                httpClient.AgregarToken(HttpContext);
                using var permiso = await httpClient.GetAsync(UrlApi("Valoracion/Permiso/" + id));

                if (permiso.IsSuccessStatusCode)
                    modelo.Permiso = await permiso.Content.ReadFromJsonAsync<PermisoValoracionViewModel>();
            }

            return View(modelo);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        [SesionActiva(Rol = SesionHelper.RolCliente)]
        public async Task<IActionResult> Valorar(GuardarValoracionViewModel modelo)
        {
            if (!ModelState.IsValid)
            {
                TempData["ErrorValoracion"] = ModelState.Values.SelectMany(v => v.Errors).First().ErrorMessage;
                return RedirectToAction(nameof(Detalle), null, new { id = modelo.ProductoId }, "valoraciones");
            }

            httpClient.AgregarToken(HttpContext);
            using var respuesta = await httpClient.PostAsJsonAsync(UrlApi("Valoracion/Guardar"), modelo);

            if (respuesta.StatusCode == HttpStatusCode.Unauthorized)
            {
                HttpContext.Session.Clear();
                TempData["MensajeError"] = "Su sesión expiró. Inicie sesión nuevamente.";
                return RedirectToAction("IniciarSesion", "Cuenta");
            }

            var mensaje = (await respuesta.Content.ReadAsStringAsync()).Trim('"');

            if (respuesta.StatusCode is HttpStatusCode.UnprocessableEntity or HttpStatusCode.BadRequest)
            {
                TempData["ErrorValoracion"] = mensaje;
                // Para no perder lo que el cliente escribió (por ejemplo, si la moderación lo rechazó)
                TempData["PuntuacionIntento"] = (int)modelo.Puntuacion;
                TempData["ComentarioIntento"] = modelo.Comentario ?? string.Empty;
            }
            else
            {
                respuesta.EnsureSuccessStatusCode();
                TempData["MensajeValoracion"] = mensaje;
            }

            return RedirectToAction(nameof(Detalle), null, new { id = modelo.ProductoId }, "valoraciones");
        }

        private async Task<List<ProductoCatalogoViewModel>> ObtenerProductos(
            string? busqueda = null, int? categoriaId = null, bool soloOfertas = false, string orden = "nombre", int? top = null)
        {
            var url = "Catalogo/Productos?orden=" + orden
                + "&soloOfertas=" + soloOfertas.ToString().ToLower()
                + (string.IsNullOrWhiteSpace(busqueda) ? "" : "&busqueda=" + Uri.EscapeDataString(busqueda))
                + (categoriaId.HasValue ? "&categoriaId=" + categoriaId.Value : "")
                + (top.HasValue ? "&top=" + top.Value : "");

            return await Obtener<List<ProductoCatalogoViewModel>>(url) ?? new();
        }

        private Task<T?> Obtener<T>(string ruta) => httpClient.GetFromJsonAsync<T>(UrlApi(ruta));

        private string UrlApi(string ruta) => configuration.GetValue<string>("Variables:ApiBaseUrl") + ruta;
    }
}
