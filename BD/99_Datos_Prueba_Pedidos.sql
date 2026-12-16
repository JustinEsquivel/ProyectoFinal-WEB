/* =====================================================================
   SúperTico - Pedidos de prueba (opcional)
   Crea pedidos del cliente de prueba en varios estados, para poder
   trabajar Mis pedidos (CU-09) y Gestionar pedidos (CU-12).
   Ejecutar después de 07_SP_Pedidos.sql. Usa el mismo SP que la aplicación,
   así que también descuenta existencias. Cada ejecución agrega 4 pedidos más.
   ===================================================================== */

USE [SuperTico_BD]
GO

SET NOCOUNT ON;

DECLARE @UsuarioId int = (SELECT UsuarioId FROM dbo.Usuario WHERE Correo = 'cliente@supertico.com');
-- Retiro mañana: así funciona aunque el script se ejecute después de la hora de cierre
DECLARE @CarritoId int, @Fecha date = DATEADD(DAY, 1, CAST(GETDATE() AS date)), @Paso int = 1;
DECLARE @Resultado TABLE (PedidoId int, Mensaje nvarchar(max));

IF NOT EXISTS (SELECT 1 FROM dbo.Carrito WHERE UsuarioId = @UsuarioId)
	INSERT INTO dbo.Carrito (UsuarioId) VALUES (@UsuarioId);

SELECT TOP (1) @CarritoId = CarritoId FROM dbo.Carrito WHERE UsuarioId = @UsuarioId ORDER BY CarritoId;

-- El carrito del cliente se respalda para no perder lo que tuviera
DECLARE @Respaldo TABLE (ProductoId int, Cantidad int);
INSERT INTO @Respaldo SELECT ProductoId, Cantidad FROM dbo.CarritoDetalle WHERE CarritoId = @CarritoId;
DELETE FROM dbo.CarritoDetalle WHERE CarritoId = @CarritoId;

WHILE @Paso <= 4
BEGIN
	-- Dos o tres productos distintos por pedido, con existencias suficientes
	INSERT INTO dbo.CarritoDetalle (CarritoId, ProductoId, Cantidad)
	SELECT TOP (2 + @Paso % 2) @CarritoId, ProductoId, @Paso % 3 + 1
	FROM dbo.Producto
	WHERE Activo = 1 AND Existencias >= 5
	ORDER BY (ProductoId * 7 + @Paso * 3) % 19;

	DELETE FROM @Resultado;
	INSERT INTO @Resultado EXEC dbo.sp_Pedido_Confirmar @UsuarioId, @Fecha;

	-- Pedido 1 queda Pendiente; 2 En preparación; 3 Listo para retiro; 4 Entregado
	UPDATE dbo.Pedido SET EstadoPedidoId = @Paso
	WHERE PedidoId = (SELECT PedidoId FROM @Resultado);

	SET @Paso += 1;
END

INSERT INTO dbo.CarritoDetalle (CarritoId, ProductoId, Cantidad)
SELECT @CarritoId, ProductoId, Cantidad FROM @Respaldo;

SELECT P.PedidoId, E.Nombre AS Estado, P.FechaRetiro, P.Total
FROM dbo.Pedido P
INNER JOIN dbo.EstadoPedido E ON E.EstadoPedidoId = P.EstadoPedidoId
ORDER BY P.PedidoId;
GO
