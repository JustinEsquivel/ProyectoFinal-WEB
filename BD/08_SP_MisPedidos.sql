USE [SuperTico_BD]
GO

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
