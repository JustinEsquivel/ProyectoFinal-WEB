# SúperTico – SC-701 Programación Avanzada en Web (Grupo 4)

Supermercado ficticio con pedidos para retiro. ASP.NET Core 10 (MVC + Web API), SQL Server, Dapper con procedimientos almacenados y JWT.

## Estructura

| Carpeta | Contenido |
|---|---|
| `BD/` | `SuperTico_BD_Completo.sql` (todo en un solo script, el que se entrega), `01_SuperTico_BD.sql` (tablas y datos de prueba), un archivo `0X_SP_*.sql` por funcionalidad y `99_Datos_Prueba_Pedidos.sql` (opcional) |
| `Proyecto-API/` | Web API (`https://localhost:7118`, documentación en `/scalar/v1`) |
| `Proyecto-WEB/` | Aplicación MVC con Razor (`https://localhost:7018`) |

## Cómo levantarlo

1. **Base de datos:** la forma más rápida es ejecutar en SSMS solo `BD/SuperTico_BD_Completo.sql`, que crea toda la base (tablas, procedimientos y datos de prueba, con los 4 pedidos del 99). Es el script que se entrega en el campus.
   Por partes: ejecute `BD/01_SuperTico_BD.sql` y luego **todos** los `BD/XX_SP_*.sql` en orden (02 al 11), como indica `BD/Orden.txt`.
   (El 01 borra y recrea la base; los SP se pueden ejecutar las veces que quiera.)
   Si necesita pedidos para probar, ejecute al final `BD/99_Datos_Prueba_Pedidos.sql`: crea 4 pedidos del cliente de prueba, uno en cada estado.
2. **Cadena de conexión:** la API usa `Server=localhost`. Si su SQL Server tiene otro nombre (por ejemplo `localhost\SQL2025` o `localhost\SQLEXPRESS`), cree el archivo
   `Proyecto-API/appsettings.Local.json` (**no se sube a GitHub**):
   ```json
   {
     "ConnectionStrings": {
       "DefaultConnection": "Server=localhost\\SQLEXPRESS; Database=SuperTico_BD; Trusted_Connection=True; TrustServerCertificate=True;"
     }
   }
   ```
   Las credenciales del correo (`Correo:Cuenta` y `Correo:Clave`) también van en ese archivo.
3. Ejecute **primero la API** y después la WEB.

Usuarios de prueba: `admin@supertico.com` / `Admin123` (Administrador) y `cliente@supertico.com` / `Cliente123` (Cliente).

## Lo que ya da la base (úsenlo, no lo dupliquen)

- **Contraseñas:** `ISeguridadService.GenerarHash(...)` y `VerificarHash(...)` en la API (PBKDF2). Nunca guarden contraseñas en texto plano.
- **Endpoints protegidos (API):** pongan `[Authorize]` o `[Authorize(Roles = "Administrador")]`. El id del usuario se obtiene con `User.FindFirstValue(ClaimTypes.NameIdentifier)`.
- **Llamar a la API con token (WEB):** `client.AgregarToken(HttpContext);` antes del `PostAsJsonAsync`/`GetAsync`.
- **Proteger pantallas (WEB):** `[SesionActiva]` (cualquier usuario) o `[SesionActiva(Rol = SesionHelper.RolAdministrador)]`.
- **Datos del usuario en la WEB:** `HttpContext.Session.GetInt32(SesionHelper.UsuarioId)`, `EstaAutenticado()`, `EsAdministrador()`.
- **Errores:** no hace falta `try/catch`. El middleware de la API y el `ErrorController` de la WEB guardan todo en la tabla `BitacoraError`.

### Pedidos (`api/Pedido`, script `07_SP_Pedidos.sql`)

Todo lo que mueve existencias ya está hecho. **No lo vuelvan a programar; llámenlo.**

| Endpoint | Quién | Qué hace |
|---|---|---|
| `POST Pedido/Confirmar` | Cliente | CU-08: convierte el carrito en pedido «Pendiente» en una transacción, envía el correo y avisa a los administradores |
| `GET Pedido/Detalle/{id}` | Cliente / Admin | Encabezado + líneas. El cliente solo ve sus pedidos (si no, 404); el admin ve cualquiera |
| `PUT Pedido/Cancelar/{id}` | Cliente / Admin | Cancela y **devuelve las existencias**. Cliente: solo los suyos en «Pendiente». Admin: cualquiera que no esté entregado ni cancelado. Si no se puede, responde 422 con el mensaje |
| `GET Pedido/ContarPendientes` | Admin | Cantidad de pedidos «Pendiente» |

- El modelo `PedidoDetalleViewModel` (WEB, `Models/Pedidos`) ya sirve para mostrar el detalle en Mis pedidos y en el admin.
- Estados (ids fijos): 1 Pendiente, 2 En preparación, 3 Listo para retiro, 4 Entregado, 5 Cancelado.

### Catálogo, ofertas y valoraciones (`api/Catalogo`, `api/Valoracion`; scripts `05` y `11`)

- **Descuento:** `Producto.PorcentajeDescuento` (0–90). El admin lo edita en «Productos e inventario». El precio que se cobra sale siempre de `dbo.fn_Producto_PrecioFinal` (catálogo, carrito y `sp_Pedido_Confirmar`), así que **no calculen el descuento a mano**: usen `PrecioFinal` (catálogo) o `Precio` (carrito, ya rebajado).
- `GET Catalogo/Productos?busqueda=&categoriaId=&soloOfertas=&orden=&top=`: `orden` = `nombre`, `recientes`, `populares`, `valoracion`, `precio_asc` o `precio_desc`. Cada producto trae `PrecioFinal`, `PromedioValoracion`, `CantidadValoraciones` y `UnidadesVendidas`.
- `GET Catalogo/Categorias` (con imagen y cantidad de productos) y `GET Catalogo/Resumen` (números del inicio).
- **Valoraciones:** `GET Valoracion/Producto/{id}` (público), `GET Valoracion/Permiso/{id}` y `POST Valoracion/Guardar` (Cliente). Solo valora quien recibió el producto en un pedido «Entregado»; una valoración por cliente y producto (se puede editar).
- **WEB:** la tarjeta de producto es un parcial reutilizable: `<partial name="_TarjetaProducto" model="producto" />`. Para precios use `FormatoHelper.Colones(monto)`.

### Notificaciones en tiempo real (SignalR)

- Hub: `/hubs/notificaciones` en la API, con el mismo JWT. La WEB se conecta sola en `_Layout` (`wwwroot/js/notificaciones.js`) cuando hay sesión.
- El administrador ve en «Panel» un contador de pedidos pendientes (`#badgePedidosPendientes`) y un aviso cuando entra o se cancela un pedido.
- El cliente recibe un aviso cuando su pedido cambia de estado. **Para avisarle desde otro controlador de la API** (por ejemplo, al cambiar el estado en CU-12), inyecte `INotificacionService`:
  ```csharp
  await _notificacion.NotificarCambioEstadoAsync(usuarioId, pedidoId, "Listo para retiro");
  ```
  Eso también actualiza el contador del administrador.

## Estándar de programación

- Nombres en español y PascalCase; las interfaces empiezan con `I` (`ICategoriaService`).
- Procedimientos almacenados con el formato `sp_Entidad_Accion` (`sp_Producto_Listar`, `sp_Categoria_Registrar`), con `CREATE OR ALTER`.
- API: `[Route("api/[controller]")]` + `[Route("Accion")]`, Dapper con `DynamicParameters`. WEB: `#region` por funcionalidad, `[ValidateAntiForgeryToken]` en los POST, y validaciones con `[Required(ErrorMessage = "...")]`.
- Comentarios `///` en las clases y en los métodos que no sean obvios.
- Trabajo en ramas `feature/...` y Pull Request a `main`; nadie hace commit directo a `main`.
