USE [SuperTico_BD]
GO

-- CU-09. El identificador del cliente proviene del token de la API.
CREATE OR ALTER PROCEDURE dbo.sp_MisPedidos_Listar
    @UsuarioId int
AS
BEGIN
    SET NOCOUNT ON;

    SELECT p.PedidoId, p.FechaPedido, p.FechaRetiro, p.Total,
           p.EstadoPedidoId, e.Nombre AS Estado
    FROM dbo.Pedido p
    INNER JOIN dbo.EstadoPedido e ON e.EstadoPedidoId = p.EstadoPedidoId
    WHERE p.UsuarioId = @UsuarioId
    ORDER BY p.FechaPedido DESC, p.PedidoId DESC;
END
GO
-- Detalle y cancelación reutilizan los procedimientos del script 07.
