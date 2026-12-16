/* =====================================================================
   SúperTico - Procedimientos del catálogo público (CU-06)
   Productos con descuento, valoraciones y ventas; categorías y resumen
   del inicio. Se puede ejecutar varias veces.
   ===================================================================== */

USE [SuperTico_BD]
GO

/* Lista los productos activos (incluye los agotados) con su precio final,
   el promedio de valoraciones y las unidades vendidas.
   Filtros: búsqueda por nombre o categoría, categoría, solo ofertas o un producto.
   @Orden: nombre | recientes | populares | valoracion | precio_asc | precio_desc
   @Top: cantidad máxima de filas (NULL = todas). */
CREATE OR ALTER PROCEDURE [dbo].[sp_Producto_CatalogoListar]
	@Busqueda		varchar(150) = NULL,
	@CategoriaId	int = NULL,
	@ProductoId		int = NULL,
	@SoloOfertas	bit = 0,
	@Orden			varchar(20) = 'nombre',
	@Top			int = NULL
AS
BEGIN
	SET NOCOUNT ON;

	SET @Busqueda = NULLIF(LTRIM(RTRIM(@Busqueda)), '');
	SET @Orden = ISNULL(@Orden, 'nombre');

	WITH Productos AS (
		SELECT	P.ProductoId, P.CategoriaId, P.Nombre, P.Descripcion,
				P.Precio,
				dbo.fn_Producto_PrecioFinal(P.Precio, P.PorcentajeDescuento) AS PrecioFinal,
				P.PorcentajeDescuento,
				P.Existencias, P.ImagenUrl,
				C.Nombre AS CategoriaNombre,
				ISNULL(V.Promedio, 0) AS PromedioValoracion,
				ISNULL(V.Cantidad, 0) AS CantidadValoraciones,
				ISNULL(VE.Unidades, 0) AS UnidadesVendidas
		FROM	dbo.Producto P
		INNER JOIN dbo.Categoria C ON C.CategoriaId = P.CategoriaId
		OUTER APPLY (
			SELECT	CAST(AVG(CAST(Puntuacion AS decimal(4, 2))) AS decimal(3, 2)) AS Promedio,
					COUNT(1) AS Cantidad
			FROM	dbo.Valoracion
			WHERE	ProductoId = P.ProductoId
		) V
		OUTER APPLY (
			-- Unidades vendidas en pedidos que no se cancelaron
			SELECT	SUM(D.Cantidad) AS Unidades
			FROM	dbo.PedidoDetalle D
			INNER JOIN dbo.Pedido PE ON PE.PedidoId = D.PedidoId
			WHERE	D.ProductoId = P.ProductoId AND PE.EstadoPedidoId <> 5
		) VE
		WHERE	P.Activo = 1
		  AND	(@Busqueda IS NULL OR P.Nombre LIKE '%' + @Busqueda + '%' OR C.Nombre LIKE '%' + @Busqueda + '%')
		  AND	(@CategoriaId IS NULL OR P.CategoriaId = @CategoriaId)
		  AND	(@ProductoId IS NULL OR P.ProductoId = @ProductoId)
		  AND	(ISNULL(@SoloOfertas, 0) = 0 OR P.PorcentajeDescuento > 0)
	)
	SELECT	TOP (ISNULL(@Top, 2147483647)) *
	FROM	Productos
	ORDER BY
		-- Los agotados van al final, salvo cuando se ordena por nombre
		CASE WHEN @Orden <> 'nombre' AND Existencias = 0 THEN 1 ELSE 0 END,
		CASE WHEN @Orden = 'recientes'   THEN ProductoId END DESC,
		CASE WHEN @Orden = 'populares'   THEN UnidadesVendidas END DESC,
		CASE WHEN @Orden = 'populares'   THEN CantidadValoraciones END DESC,
		CASE WHEN @Orden = 'valoracion'  THEN PromedioValoracion END DESC,
		CASE WHEN @Orden = 'valoracion'  THEN CantidadValoraciones END DESC,
		CASE WHEN @Orden = 'precio_asc'  THEN PrecioFinal END ASC,
		CASE WHEN @Orden = 'precio_desc' THEN PrecioFinal END DESC,
		Nombre, ProductoId;
END
GO

/* Categorías para el carrusel y el filtro, con su imagen y la cantidad de productos activos. */
CREATE OR ALTER PROCEDURE [dbo].[sp_Categoria_CatalogoListar]
AS
BEGIN
	SET NOCOUNT ON;

	SELECT	C.CategoriaId, C.Nombre, C.Descripcion, C.ImagenUrl,
			(SELECT COUNT(1) FROM dbo.Producto P WHERE P.CategoriaId = C.CategoriaId AND P.Activo = 1) AS CantidadProductos
	FROM	dbo.Categoria C
	ORDER BY C.Nombre;
END
GO

/* Números reales para el inicio: productos, categorías, clientes y ofertas vigentes. */
CREATE OR ALTER PROCEDURE [dbo].[sp_Catalogo_Resumen]
AS
BEGIN
	SET NOCOUNT ON;

	SELECT	(SELECT COUNT(1) FROM dbo.Producto WHERE Activo = 1) AS CantidadProductos,
			(SELECT COUNT(1) FROM dbo.Categoria) AS CantidadCategorias,
			(SELECT COUNT(1) FROM dbo.Usuario WHERE RolId = 2 AND Activo = 1) AS CantidadClientes,
			(SELECT ISNULL(MAX(PorcentajeDescuento), 0) FROM dbo.Producto WHERE Activo = 1) AS DescuentoMaximo,
			(SELECT COUNT(1) FROM dbo.Producto WHERE Activo = 1 AND PorcentajeDescuento > 0) AS CantidadOfertas;
END
GO
