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
        P.Total,
        P.FechaEntrega,
        P.JustificacionEntrega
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

/* Avanza el pedido al siguiente estado: Pendiente → En preparación → Listo para retiro → Entregado.
   Reglas para pasar a "Entregado":
   - Después de la hora de cierre (@HoraCierre) no se entregan pedidos.
   - Si todavía no es la fecha de retiro, se exige una justificación (mínimo 10 caracteres),
     que queda guardada en el pedido junto con la fecha de entrega. */
CREATE OR ALTER PROCEDURE dbo.sp_AdminPedido_CambiarEstado
    @PedidoId int,
    @EstadoActualId int,
    @Justificacion varchar(250) = NULL,
    @HoraCierre int = 20
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @EstadoGuardado int;
    DECLARE @UsuarioId int;
    DECLARE @FechaRetiro date;
    DECLARE @Ahora datetime = GETDATE();

    SET @Justificacion = NULLIF(LTRIM(RTRIM(@Justificacion)), '');

    BEGIN TRANSACTION;

    SELECT
        @EstadoGuardado = EstadoPedidoId,
        @UsuarioId = UsuarioId,
        @FechaRetiro = CONVERT(date, FechaRetiro)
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

    /* Reglas de la entrega (estado 3 → 4) */
    IF @EstadoGuardado = 3
    BEGIN
        IF DATEPART(HOUR, @Ahora) >= @HoraCierre
        BEGIN
            ROLLBACK TRANSACTION;

            SELECT
                @UsuarioId AS UsuarioId,
                @EstadoGuardado AS EstadoPedidoId,
                CONCAT(N'El supermercado ya cerró (cierra a las ', @HoraCierre,
                       N':00). El pedido se puede entregar a partir de mañana.') AS Mensaje;

            RETURN;
        END;

        IF @FechaRetiro > CONVERT(date, @Ahora) AND
           (@Justificacion IS NULL OR LEN(@Justificacion) < 10)
        BEGIN
            ROLLBACK TRANSACTION;

            SELECT
                @UsuarioId AS UsuarioId,
                @EstadoGuardado AS EstadoPedidoId,
                CONCAT(N'El pedido está programado para retirarse el ', FORMAT(@FechaRetiro, 'dd/MM/yyyy'),
                       N'. Para entregarlo antes indique la justificación (mínimo 10 caracteres).') AS Mensaje;

            RETURN;
        END;
    END;

    UPDATE dbo.Pedido
    SET EstadoPedidoId = @EstadoGuardado + 1,
        FechaEntrega = CASE WHEN @EstadoGuardado = 3 THEN @Ahora ELSE FechaEntrega END,
        JustificacionEntrega = CASE
            WHEN @EstadoGuardado = 3 AND @FechaRetiro > CONVERT(date, @Ahora) THEN @Justificacion
            ELSE JustificacionEntrega
        END
    WHERE PedidoId = @PedidoId;

    COMMIT TRANSACTION;

    SELECT
        @UsuarioId AS UsuarioId,
        @EstadoGuardado + 1 AS EstadoPedidoId,
        CAST(NULL AS nvarchar(200)) AS Mensaje;
END
GO