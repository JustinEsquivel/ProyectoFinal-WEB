
USE [SuperTico_BD]
GO

CREATE OR ALTER PROCEDURE dbo.sp_AdminPedido_Listar
    @EstadoPedidoId int = NULL,
    @Desde date = NULL,
    @Hasta date = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        P.PedidoId,
        P.UsuarioId,
        U.NombreUsuario,
        U.Correo,
        P.EstadoPedidoId,
        E.Nombre AS Estado,
        P.FechaPedido,
        P.FechaRetiro,
        P.Total
    FROM dbo.Pedido P
    INNER JOIN dbo.Usuario U
        ON U.UsuarioId = P.UsuarioId
    INNER JOIN dbo.EstadoPedido E
        ON E.EstadoPedidoId = P.EstadoPedidoId
    WHERE
        (@EstadoPedidoId IS NULL OR P.EstadoPedidoId = @EstadoPedidoId)
        AND (@Desde IS NULL OR P.FechaPedido >= @Desde)
        AND (
            @Hasta IS NULL
            OR CONVERT(date, P.FechaPedido) <= @Hasta
        )
    ORDER BY P.FechaPedido DESC, P.PedidoId DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_AdminPedido_CambiarEstado
    @PedidoId int,
    @EstadoActualId int
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @EstadoGuardado int;
    DECLARE @UsuarioId int;

    BEGIN TRANSACTION;

    SELECT
        @EstadoGuardado = EstadoPedidoId,
        @UsuarioId = UsuarioId
    FROM dbo.Pedido WITH (UPDLOCK, HOLDLOCK)
    WHERE PedidoId = @PedidoId;

    IF @EstadoGuardado IS NULL
    BEGIN
        ROLLBACK TRANSACTION;

        SELECT
            CAST(NULL AS int) AS UsuarioId,
            CAST(NULL AS int) AS EstadoPedidoId,
            N'El pedido no existe.' AS Mensaje;

        RETURN;
    END;

    IF @EstadoGuardado IN (4, 5)
    BEGIN
        ROLLBACK TRANSACTION;

        SELECT
            @UsuarioId AS UsuarioId,
            @EstadoGuardado AS EstadoPedidoId,
            N'No se puede modificar un pedido entregado o cancelado.' AS Mensaje;

        RETURN;
    END;

    IF @EstadoActualId IS NULL
       OR @EstadoGuardado <> @EstadoActualId
    BEGIN
        ROLLBACK TRANSACTION;

        SELECT
            @UsuarioId AS UsuarioId,
            @EstadoGuardado AS EstadoPedidoId,
            N'El estado cambió. Revise la información actualizada.' AS Mensaje;

        RETURN;
    END;

    UPDATE dbo.Pedido
    SET EstadoPedidoId = @EstadoGuardado + 1
    WHERE PedidoId = @PedidoId;

    COMMIT TRANSACTION;

    SELECT
        @UsuarioId AS UsuarioId,
        @EstadoGuardado + 1 AS EstadoPedidoId,
        CAST(NULL AS nvarchar(200)) AS Mensaje;
END
GO