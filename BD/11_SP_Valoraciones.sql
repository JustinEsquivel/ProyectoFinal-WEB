/* =====================================================================
   SúperTico - Valoraciones de productos (Justin)
   El cliente califica de 1 a 5 estrellas un producto que ya recibió.
   Se puede ejecutar varias veces.
   ===================================================================== */

USE [SuperTico_BD]
GO

/* Indica si el cliente puede valorar el producto (lo recibió en un pedido "Entregado")
   y, si ya lo valoró, devuelve su valoración para editarla. */
CREATE OR ALTER PROCEDURE [dbo].[sp_Valoracion_ConsultarPermiso]
	@UsuarioId	int,
	@ProductoId	int
AS
BEGIN
	SET NOCOUNT ON;

	SELECT	CAST(CASE WHEN EXISTS (
				SELECT	1
				FROM	dbo.PedidoDetalle D
				INNER JOIN dbo.Pedido P ON P.PedidoId = D.PedidoId
				WHERE	P.UsuarioId = @UsuarioId AND D.ProductoId = @ProductoId AND P.EstadoPedidoId = 4
			) THEN 1 ELSE 0 END AS bit) AS PuedeValorar,
			V.Puntuacion,
			V.Comentario
	FROM	(SELECT 1 AS Fila) F
	LEFT JOIN dbo.Valoracion V ON V.UsuarioId = @UsuarioId AND V.ProductoId = @ProductoId;
END
GO

/* Guarda la valoración del cliente (la crea o la actualiza).
   Devuelve Mensaje NULL si se guardó, o el motivo por el que no se pudo. */
CREATE OR ALTER PROCEDURE [dbo].[sp_Valoracion_Guardar]
	@UsuarioId	int,
	@ProductoId	int,
	@Puntuacion	tinyint,
	@Comentario	varchar(250) = NULL
AS
BEGIN
	SET NOCOUNT ON;

	IF @Puntuacion NOT BETWEEN 1 AND 5
	BEGIN
		SELECT N'Seleccione de 1 a 5 estrellas.' AS Mensaje;
		RETURN;
	END

	IF NOT EXISTS (
		SELECT	1
		FROM	dbo.PedidoDetalle D
		INNER JOIN dbo.Pedido P ON P.PedidoId = D.PedidoId
		WHERE	P.UsuarioId = @UsuarioId AND D.ProductoId = @ProductoId AND P.EstadoPedidoId = 4
	)
	BEGIN
		SELECT N'Solo puede valorar productos que ya recibió en un pedido entregado.' AS Mensaje;
		RETURN;
	END

	SET @Comentario = NULLIF(LTRIM(RTRIM(@Comentario)), '');

	UPDATE	dbo.Valoracion
	SET		Puntuacion = @Puntuacion,
			Comentario = @Comentario,
			Fecha = GETDATE()
	WHERE	UsuarioId = @UsuarioId AND ProductoId = @ProductoId;

	IF @@ROWCOUNT = 0
		INSERT INTO dbo.Valoracion (ProductoId, UsuarioId, Puntuacion, Comentario)
		VALUES (@ProductoId, @UsuarioId, @Puntuacion, @Comentario);

	SELECT CAST(NULL AS nvarchar(200)) AS Mensaje;
END
GO

/* Últimas valoraciones de un producto, con el nombre de quien la hizo. */
CREATE OR ALTER PROCEDURE [dbo].[sp_Valoracion_ListarPorProducto]
	@ProductoId	int
AS
BEGIN
	SET NOCOUNT ON;

	SELECT	TOP (20)
			V.Puntuacion,
			V.Comentario,
			V.Fecha,
			U.NombreUsuario
	FROM	dbo.Valoracion V
	INNER JOIN dbo.Usuario U ON U.UsuarioId = V.UsuarioId
	WHERE	V.ProductoId = @ProductoId
	ORDER BY V.Fecha DESC;
END
GO
