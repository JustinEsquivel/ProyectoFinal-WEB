/* =====================================================================
   SúperTico - Procedimientos de pedidos (Justin)
   CU-08 Confirmar pedido para retiro y los procedimientos compartidos
   que mueven existencias (cancelar) o que usan CU-09 y CU-12 (detalle).
   Convención: sp_Entidad_Accion. Se puede ejecutar varias veces.

   Estados (EstadoPedido, ids fijos del script 01):
   1 Pendiente | 2 En preparación | 3 Listo para retiro | 4 Entregado | 5 Cancelado
   ===================================================================== */

USE [SuperTico_BD]
GO

/* Datos de la entrega (los usa CU-12): por si la base se creó antes de agregarlos al script 01. */
IF COL_LENGTH('dbo.Pedido', 'FechaEntrega') IS NULL
	ALTER TABLE dbo.Pedido ADD FechaEntrega datetime NULL;
GO

IF COL_LENGTH('dbo.Pedido', 'JustificacionEntrega') IS NULL
	ALTER TABLE dbo.Pedido ADD JustificacionEntrega varchar(250) NULL;
GO

/* CU-08: convierte el carrito del usuario en un pedido "Pendiente".
   Todo ocurre en una sola transacción: valida la fecha, bloquea los productos,
   verifica existencias, crea Pedido y PedidoDetalle con el precio vigente,
   descuenta existencias y vacía el carrito.
   Devuelve una fila: PedidoId (> 0 si se creó) y Mensaje (NULL si todo salió bien). */
CREATE OR ALTER PROCEDURE [dbo].[sp_Pedido_Confirmar]
	@UsuarioId		int,
	@FechaRetiro	date,
	@HoraCierre		int = 20
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	DECLARE @Hoy date = CAST(GETDATE() AS date);

	-- Regla de negocio: la fecha de retiro va de hoy a los siguientes 7 días.
	-- Si ya pasó la hora de cierre del supermercado, el retiro es a partir de mañana.
	IF DATEPART(HOUR, GETDATE()) >= @HoraCierre AND @FechaRetiro = @Hoy
	BEGIN
		SELECT 0 AS PedidoId, CONCAT(N'El supermercado ya cerró (cierra a las ', @HoraCierre, N':00). Elija una fecha de retiro a partir de mañana.') AS Mensaje;
		RETURN;
	END

	IF @FechaRetiro IS NULL OR @FechaRetiro < @Hoy OR @FechaRetiro > DATEADD(DAY, 7, @Hoy)
	BEGIN
		SELECT 0 AS PedidoId, N'La fecha de retiro debe estar entre hoy y los próximos 7 días.' AS Mensaje;
		RETURN;
	END

	BEGIN TRANSACTION;

	-- Bloquea al usuario para que dos confirmaciones simultáneas no usen el mismo carrito
	DECLARE @UsuarioActivo bit;
	SELECT	@UsuarioActivo = Activo
	FROM	dbo.Usuario WITH (UPDLOCK, HOLDLOCK)
	WHERE	UsuarioId = @UsuarioId;

	IF ISNULL(@UsuarioActivo, 0) = 0
	BEGIN
		ROLLBACK TRANSACTION;
		SELECT 0 AS PedidoId, N'Su cuenta no está activa.' AS Mensaje;
		RETURN;
	END

	DECLARE @CarritoId int;
	SELECT	TOP (1) @CarritoId = CarritoId
	FROM	dbo.Carrito
	WHERE	UsuarioId = @UsuarioId
	ORDER BY CarritoId;

	IF NOT EXISTS (SELECT 1 FROM dbo.CarritoDetalle WHERE CarritoId = @CarritoId)
	BEGIN
		ROLLBACK TRANSACTION;
		SELECT 0 AS PedidoId, N'Su carrito está vacío.' AS Mensaje;
		RETURN;
	END

	-- Bloquea los productos del carrito hasta terminar, para que nadie más descuente esas existencias
	DECLARE @Bloqueados int;
	SELECT	@Bloqueados = COUNT(1)
	FROM	dbo.Producto P WITH (UPDLOCK, HOLDLOCK)
	INNER JOIN dbo.CarritoDetalle D ON D.ProductoId = P.ProductoId
	WHERE	D.CarritoId = @CarritoId;

	-- Flujo alterno 4a: si algún producto no alcanza, no se crea el pedido y se indican los productos
	DECLARE @Problemas nvarchar(max);
	SELECT	@Problemas = STRING_AGG(CONVERT(nvarchar(max),
				CASE WHEN P.Activo = 0
					 THEN CONCAT(P.Nombre, N' (ya no está disponible)')
					 ELSE CONCAT(P.Nombre, N' (pidió ', D.Cantidad, N', hay ', P.Existencias, N')')
				END), N'; ')
	FROM	dbo.CarritoDetalle D
	INNER JOIN dbo.Producto P ON P.ProductoId = D.ProductoId
	WHERE	D.CarritoId = @CarritoId
	  AND	(P.Activo = 0 OR P.Existencias < D.Cantidad);

	IF @Problemas IS NOT NULL
	BEGIN
		ROLLBACK TRANSACTION;
		SELECT 0 AS PedidoId, N'Ajuste estos productos en su carrito: ' + @Problemas AS Mensaje;
		RETURN;
	END

	-- Se cobra el precio con descuento (el mismo que se muestra en el catálogo y el carrito)
	DECLARE @Total decimal(10, 2);
	SELECT	@Total = SUM(D.Cantidad * dbo.fn_Producto_PrecioFinal(P.Precio, P.PorcentajeDescuento))
	FROM	dbo.CarritoDetalle D
	INNER JOIN dbo.Producto P ON P.ProductoId = D.ProductoId
	WHERE	D.CarritoId = @CarritoId;

	INSERT INTO dbo.Pedido (UsuarioId, EstadoPedidoId, FechaRetiro, Total)
	VALUES (@UsuarioId, 1, @FechaRetiro, @Total);

	DECLARE @PedidoId int = CONVERT(int, SCOPE_IDENTITY());

	-- PrecioUnitario guarda el precio del momento: si después cambia el catálogo, el pedido no cambia
	INSERT INTO dbo.PedidoDetalle (PedidoId, ProductoId, Cantidad, PrecioUnitario)
	SELECT	@PedidoId, D.ProductoId, D.Cantidad, dbo.fn_Producto_PrecioFinal(P.Precio, P.PorcentajeDescuento)
	FROM	dbo.CarritoDetalle D
	INNER JOIN dbo.Producto P ON P.ProductoId = D.ProductoId
	WHERE	D.CarritoId = @CarritoId;

	UPDATE	P
	SET		P.Existencias = P.Existencias - D.Cantidad
	FROM	dbo.Producto P
	INNER JOIN dbo.CarritoDetalle D ON D.ProductoId = P.ProductoId
	WHERE	D.CarritoId = @CarritoId;

	DELETE FROM dbo.CarritoDetalle WHERE CarritoId = @CarritoId;

	COMMIT TRANSACTION;

	SELECT @PedidoId AS PedidoId, CAST(NULL AS nvarchar(max)) AS Mensaje;
END
GO

/* Detalle de un pedido. Lo usan CU-08 (confirmación y correo), CU-09 (Mis pedidos) y CU-12 (admin).
   @UsuarioId = id del cliente: solo devuelve el pedido si es suyo (CU-09, flujo 3a).
   @UsuarioId = NULL: el administrador puede ver cualquier pedido.
   Devuelve dos resultados: 1) encabezado del pedido, 2) líneas del detalle. */
CREATE OR ALTER PROCEDURE [dbo].[sp_Pedido_ConsultarDetalle]
	@PedidoId	int,
	@UsuarioId	int = NULL
AS
BEGIN
	SET NOCOUNT ON;

	SELECT	P.PedidoId,
			P.UsuarioId,
			U.NombreUsuario,
			U.Correo,
			P.EstadoPedidoId,
			E.Nombre AS Estado,
			P.FechaPedido,
			P.FechaRetiro,
			P.Total,
			P.FechaEntrega,
			P.JustificacionEntrega
	FROM	dbo.Pedido P
	INNER JOIN dbo.Usuario U ON U.UsuarioId = P.UsuarioId
	INNER JOIN dbo.EstadoPedido E ON E.EstadoPedidoId = P.EstadoPedidoId
	WHERE	P.PedidoId = @PedidoId
	  AND	(@UsuarioId IS NULL OR P.UsuarioId = @UsuarioId);

	SELECT	D.ProductoId,
			PR.Nombre,
			PR.ImagenUrl,
			D.Cantidad,
			D.PrecioUnitario,
			CAST(D.Cantidad * D.PrecioUnitario AS decimal(10, 2)) AS Subtotal
	FROM	dbo.PedidoDetalle D
	INNER JOIN dbo.Pedido P ON P.PedidoId = D.PedidoId
	INNER JOIN dbo.Producto PR ON PR.ProductoId = D.ProductoId
	WHERE	D.PedidoId = @PedidoId
	  AND	(@UsuarioId IS NULL OR P.UsuarioId = @UsuarioId)
	ORDER BY PR.Nombre;
END
GO

/* Cancela un pedido y devuelve las existencias. Lo usan CU-09 (cliente) y CU-12 (administrador).
   @UsuarioId = id del cliente: solo su pedido y solo si está "Pendiente" (CU-09, flujo 4a).
   @UsuarioId = NULL: el administrador puede cancelar cualquier pedido que no esté
   "Entregado" ni "Cancelado" (CU-12, flujos 4a y 4b).
   Devuelve una fila: UsuarioId (dueño del pedido) y Mensaje (NULL si se canceló). */
CREATE OR ALTER PROCEDURE [dbo].[sp_Pedido_Cancelar]
	@PedidoId	int,
	@UsuarioId	int = NULL
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	BEGIN TRANSACTION;

	DECLARE @EstadoActual int, @Dueno int;
	SELECT	@EstadoActual = EstadoPedidoId,
			@Dueno = UsuarioId
	FROM	dbo.Pedido WITH (UPDLOCK, HOLDLOCK)
	WHERE	PedidoId = @PedidoId;

	IF @EstadoActual IS NULL OR (@UsuarioId IS NOT NULL AND @Dueno <> @UsuarioId)
	BEGIN
		ROLLBACK TRANSACTION;
		SELECT CAST(NULL AS int) AS UsuarioId, N'El pedido no existe.' AS Mensaje;
		RETURN;
	END

	IF @EstadoActual IN (4, 5)
	BEGIN
		ROLLBACK TRANSACTION;
		SELECT @Dueno AS UsuarioId, N'No se puede modificar un pedido entregado o cancelado.' AS Mensaje;
		RETURN;
	END

	IF @UsuarioId IS NOT NULL AND @EstadoActual <> 1
	BEGIN
		ROLLBACK TRANSACTION;
		SELECT @Dueno AS UsuarioId, N'Solo puede cancelar pedidos en estado Pendiente.' AS Mensaje;
		RETURN;
	END

	UPDATE	PR
	SET		PR.Existencias = PR.Existencias + D.Cantidad
	FROM	dbo.Producto PR
	INNER JOIN dbo.PedidoDetalle D ON D.ProductoId = PR.ProductoId
	WHERE	D.PedidoId = @PedidoId;

	UPDATE	dbo.Pedido
	SET		EstadoPedidoId = 5
	WHERE	PedidoId = @PedidoId;

	COMMIT TRANSACTION;

	SELECT @Dueno AS UsuarioId, CAST(NULL AS nvarchar(200)) AS Mensaje;
END
GO

/* Cantidad de pedidos "Pendiente": alimenta el contador del menú del administrador. */
CREATE OR ALTER PROCEDURE [dbo].[sp_Pedido_ContarPendientes]
AS
BEGIN
	SET NOCOUNT ON;

	SELECT COUNT(1) FROM dbo.Pedido WHERE EstadoPedidoId = 1;
END
GO
