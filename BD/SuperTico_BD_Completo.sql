/* =====================================================================
   SúperTico - SC-701 Programación Avanzada en Web - Grupo 4
   Script completo de la base de datos SuperTico_BD.

   Contiene, en orden, todo lo de la carpeta BD:
     01_SuperTico_BD.sql           Base de datos, tablas y datos iniciales
     02_SP_Base.sql                Inicio de sesión y bitácora de errores
     03_SP_AdminCatalogo.sql       Administración de categorías y productos (CU-10, CU-11)
     04_SP_Cuentas.sql             Registro, recuperación y cambio de contraseña
     05_SP_Catalogo.sql            Catálogo público (CU-06)
     06_SP_Carrito.sql             Carrito de compras (CU-07)
     07_SP_Pedidos.sql             Confirmar, consultar y cancelar pedidos (CU-08)
     08_SP_MisPedidos.sql          Mis pedidos (CU-09)
     09_SP_AdminPedidos.sql        Gestionar pedidos (CU-12)
     10_SP_AdminUsuarios.sql       Administrar usuarios y Mi perfil (CU-13)
     11_SP_Valoraciones.sql        Valoraciones de productos
     99_Datos_Prueba_Pedidos.sql   Pedidos de prueba en cada estado

   Ejecútelo completo de una sola vez (en SSMS: F5). BORRA y vuelve a
   crear la base SuperTico_BD con las tablas, los procedimientos
   almacenados y los datos de prueba.

   Usuarios de prueba:
     admin@supertico.com   / Admin123    (Administrador)
     cliente@supertico.com / Cliente123  (Cliente, con 4 pedidos de prueba)
     maria@supertico.com, jose@supertico.com, ana@supertico.com / Cliente123
   ===================================================================== */

/* #####################################################################
   01_SuperTico_BD.sql - Base de datos, tablas y datos iniciales
   ##################################################################### */

/* =====================================================================
   SúperTico - SC-701 Programación Avanzada en Web - Grupo 4
   Script 01: creación de la base de datos, tablas y datos iniciales.

   ⚠ Este script BORRA y vuelve a crear la base SuperTico_BD.
     Ejecútelo solo la primera vez o cuando quiera reiniciar los datos.
     Después ejecute los archivos SP_*.sql (cada uno se puede volver a
     ejecutar sin problema porque usan CREATE OR ALTER).

   Usuarios de prueba:
     admin@supertico.com    / Admin123    (Administrador)
     cliente@supertico.com  / Cliente123  (Cliente)
   ===================================================================== */

USE [master]
GO

IF DB_ID('SuperTico_BD') IS NOT NULL
BEGIN
	ALTER DATABASE [SuperTico_BD] SET SINGLE_USER WITH ROLLBACK IMMEDIATE
	DROP DATABASE [SuperTico_BD]
END
GO

CREATE DATABASE [SuperTico_BD]
GO

USE [SuperTico_BD]
GO

/* ---------------------------------------------------------------------
   Tablas
   --------------------------------------------------------------------- */

CREATE TABLE [dbo].[Rol](
	[RolId]		[int] IDENTITY(1,1) NOT NULL,
	[Nombre]	[varchar](50) NOT NULL,
 CONSTRAINT [PK_Rol] PRIMARY KEY CLUSTERED ([RolId] ASC),
 CONSTRAINT [UK_Rol_Nombre] UNIQUE ([Nombre])
)
GO

CREATE TABLE [dbo].[Usuario](
	[UsuarioId]		[int] IDENTITY(1,1) NOT NULL,
	[NombreUsuario]	[varchar](50) NOT NULL,
	[Correo]		[varchar](150) NOT NULL,
	[Contrasena]	[varchar](256) NOT NULL,
	[RolId]			[int] NOT NULL,
	[FechaRegistro]	[datetime] NOT NULL CONSTRAINT [DF_Usuario_FechaRegistro] DEFAULT (GETDATE()),
	[Activo]		[bit] NOT NULL CONSTRAINT [DF_Usuario_Activo] DEFAULT (1),
 CONSTRAINT [PK_Usuario] PRIMARY KEY CLUSTERED ([UsuarioId] ASC),
 CONSTRAINT [UK_Usuario_Correo] UNIQUE ([Correo]),
 CONSTRAINT [FK_Usuario_Rol] FOREIGN KEY ([RolId]) REFERENCES [dbo].[Rol]([RolId])
)
GO

CREATE TABLE [dbo].[Categoria](
	[CategoriaId]	[int] IDENTITY(1,1) NOT NULL,
	[Nombre]		[varchar](100) NOT NULL,
	[Descripcion]	[varchar](250) NULL,
	[ImagenUrl]		[varchar](300) NULL,
 CONSTRAINT [PK_Categoria] PRIMARY KEY CLUSTERED ([CategoriaId] ASC),
 CONSTRAINT [UK_Categoria_Nombre] UNIQUE ([Nombre])
)
GO

CREATE TABLE [dbo].[Producto](
	[ProductoId]	[int] IDENTITY(1,1) NOT NULL,
	[CategoriaId]	[int] NOT NULL,
	[Nombre]		[varchar](150) NOT NULL,
	[Descripcion]	[varchar](500) NULL,
	[Precio]		[decimal](10, 2) NOT NULL,
	[Existencias]	[int] NOT NULL,
	[ImagenUrl]		[varchar](300) NULL,
	[Activo]		[bit] NOT NULL CONSTRAINT [DF_Producto_Activo] DEFAULT (1),
	[PorcentajeDescuento] [tinyint] NOT NULL CONSTRAINT [DF_Producto_PorcentajeDescuento] DEFAULT (0),
 CONSTRAINT [PK_Producto] PRIMARY KEY CLUSTERED ([ProductoId] ASC),
 CONSTRAINT [FK_Producto_Categoria] FOREIGN KEY ([CategoriaId]) REFERENCES [dbo].[Categoria]([CategoriaId]),
 CONSTRAINT [CK_Producto_Precio] CHECK ([Precio] > 0),
 CONSTRAINT [CK_Producto_Existencias] CHECK ([Existencias] >= 0),
 CONSTRAINT [CK_Producto_PorcentajeDescuento] CHECK ([PorcentajeDescuento] BETWEEN 0 AND 90)
)
GO

/* Precio que se cobra: el precio con el descuento aplicado, redondeado al colón.
   La usan el catálogo, el carrito y la confirmación del pedido, para que siempre coincidan. */
CREATE FUNCTION [dbo].[fn_Producto_PrecioFinal] (@Precio decimal(10, 2), @PorcentajeDescuento tinyint)
RETURNS decimal(10, 2)
AS
BEGIN
	RETURN CAST(ROUND(@Precio * (100 - @PorcentajeDescuento) / 100.0, 0) AS decimal(10, 2));
END
GO

CREATE TABLE [dbo].[Carrito](
	[CarritoId]		[int] IDENTITY(1,1) NOT NULL,
	[UsuarioId]		[int] NOT NULL,
	[FechaCreacion]	[datetime] NOT NULL CONSTRAINT [DF_Carrito_FechaCreacion] DEFAULT (GETDATE()),
 CONSTRAINT [PK_Carrito] PRIMARY KEY CLUSTERED ([CarritoId] ASC),
 CONSTRAINT [FK_Carrito_Usuario] FOREIGN KEY ([UsuarioId]) REFERENCES [dbo].[Usuario]([UsuarioId])
)
GO

CREATE TABLE [dbo].[CarritoDetalle](
	[CarritoDetalleId]	[int] IDENTITY(1,1) NOT NULL,
	[CarritoId]			[int] NOT NULL,
	[ProductoId]		[int] NOT NULL,
	[Cantidad]			[int] NOT NULL,
 CONSTRAINT [PK_CarritoDetalle] PRIMARY KEY CLUSTERED ([CarritoDetalleId] ASC),
 CONSTRAINT [UK_CarritoDetalle_Carrito_Producto] UNIQUE ([CarritoId], [ProductoId]),
 CONSTRAINT [FK_CarritoDetalle_Carrito] FOREIGN KEY ([CarritoId]) REFERENCES [dbo].[Carrito]([CarritoId]),
 CONSTRAINT [FK_CarritoDetalle_Producto] FOREIGN KEY ([ProductoId]) REFERENCES [dbo].[Producto]([ProductoId]),
 CONSTRAINT [CK_CarritoDetalle_Cantidad] CHECK ([Cantidad] > 0)
)
GO

CREATE TABLE [dbo].[EstadoPedido](
	[EstadoPedidoId]	[int] IDENTITY(1,1) NOT NULL,
	[Nombre]			[varchar](50) NOT NULL,
 CONSTRAINT [PK_EstadoPedido] PRIMARY KEY CLUSTERED ([EstadoPedidoId] ASC),
 CONSTRAINT [UK_EstadoPedido_Nombre] UNIQUE ([Nombre])
)
GO

CREATE TABLE [dbo].[Pedido](
	[PedidoId]			[int] IDENTITY(1,1) NOT NULL,
	[UsuarioId]			[int] NOT NULL,
	[EstadoPedidoId]	[int] NOT NULL,
	[FechaPedido]		[datetime] NOT NULL CONSTRAINT [DF_Pedido_FechaPedido] DEFAULT (GETDATE()),
	[FechaRetiro]		[datetime] NULL,
	[Total]				[decimal](10, 2) NOT NULL,
	[FechaEntrega]		[datetime] NULL,
	[JustificacionEntrega]	[varchar](250) NULL,
 CONSTRAINT [PK_Pedido] PRIMARY KEY CLUSTERED ([PedidoId] ASC),
 CONSTRAINT [FK_Pedido_Usuario] FOREIGN KEY ([UsuarioId]) REFERENCES [dbo].[Usuario]([UsuarioId]),
 CONSTRAINT [FK_Pedido_EstadoPedido] FOREIGN KEY ([EstadoPedidoId]) REFERENCES [dbo].[EstadoPedido]([EstadoPedidoId])
)
GO

CREATE TABLE [dbo].[PedidoDetalle](
	[PedidoDetalleId]	[int] IDENTITY(1,1) NOT NULL,
	[PedidoId]			[int] NOT NULL,
	[ProductoId]		[int] NOT NULL,
	[Cantidad]			[int] NOT NULL,
	[PrecioUnitario]	[decimal](10, 2) NOT NULL,
 CONSTRAINT [PK_PedidoDetalle] PRIMARY KEY CLUSTERED ([PedidoDetalleId] ASC),
 CONSTRAINT [FK_PedidoDetalle_Pedido] FOREIGN KEY ([PedidoId]) REFERENCES [dbo].[Pedido]([PedidoId]),
 CONSTRAINT [FK_PedidoDetalle_Producto] FOREIGN KEY ([ProductoId]) REFERENCES [dbo].[Producto]([ProductoId]),
 CONSTRAINT [CK_PedidoDetalle_Cantidad] CHECK ([Cantidad] > 0)
)
GO

/* Valoraciones de 1 a 5 estrellas. Un cliente valora un producto una sola vez (puede cambiarla)
   y solo si lo recibió en un pedido "Entregado" (se valida en sp_Valoracion_Guardar). */
CREATE TABLE [dbo].[Valoracion](
	[ValoracionId]	[int] IDENTITY(1,1) NOT NULL,
	[ProductoId]	[int] NOT NULL,
	[UsuarioId]		[int] NOT NULL,
	[Puntuacion]	[tinyint] NOT NULL,
	[Comentario]	[varchar](250) NULL,
	[Fecha]			[datetime] NOT NULL CONSTRAINT [DF_Valoracion_Fecha] DEFAULT (GETDATE()),
 CONSTRAINT [PK_Valoracion] PRIMARY KEY CLUSTERED ([ValoracionId] ASC),
 CONSTRAINT [UK_Valoracion_Producto_Usuario] UNIQUE ([ProductoId], [UsuarioId]),
 CONSTRAINT [FK_Valoracion_Producto] FOREIGN KEY ([ProductoId]) REFERENCES [dbo].[Producto]([ProductoId]),
 CONSTRAINT [FK_Valoracion_Usuario] FOREIGN KEY ([UsuarioId]) REFERENCES [dbo].[Usuario]([UsuarioId]),
 CONSTRAINT [CK_Valoracion_Puntuacion] CHECK ([Puntuacion] BETWEEN 1 AND 5)
)
GO

/* Registro de errores del sistema (requisito técnico del proyecto).
   La llena el middleware de la API y el ErrorController de la WEB. */
CREATE TABLE [dbo].[BitacoraError](
	[BitacoraErrorId]	[int] IDENTITY(1,1) NOT NULL,
	[Fecha]				[datetime] NOT NULL CONSTRAINT [DF_BitacoraError_Fecha] DEFAULT (GETDATE()),
	[Origen]			[varchar](20) NOT NULL,
	[Ruta]				[varchar](300) NULL,
	[Mensaje]			[varchar](max) NOT NULL,
	[Detalle]			[varchar](max) NULL,
	[UsuarioId]			[int] NULL,
 CONSTRAINT [PK_BitacoraError] PRIMARY KEY CLUSTERED ([BitacoraErrorId] ASC)
)
GO

/* ---------------------------------------------------------------------
   Datos iniciales
   --------------------------------------------------------------------- */

SET IDENTITY_INSERT [dbo].[Rol] ON
INSERT [dbo].[Rol] ([RolId], [Nombre]) VALUES
	(1, 'Administrador'),
	(2, 'Cliente')
SET IDENTITY_INSERT [dbo].[Rol] OFF
GO

SET IDENTITY_INSERT [dbo].[EstadoPedido] ON
INSERT [dbo].[EstadoPedido] ([EstadoPedidoId], [Nombre]) VALUES
	(1, 'Pendiente'),
	(2, 'En preparación'),
	(3, 'Listo para retiro'),
	(4, 'Entregado'),
	(5, 'Cancelado')
SET IDENTITY_INSERT [dbo].[EstadoPedido] OFF
GO

/* Contraseñas guardadas con PBKDF2-SHA256 (mismo formato que SeguridadService de la API) */
INSERT [dbo].[Usuario] ([NombreUsuario], [Correo], [Contrasena], [RolId]) VALUES
	('Administrador SúperTico', 'admin@supertico.com',   '0eCiOoAgTXICGc9d3KrXMx8fGqKAVdXYy7Cdh+HPRCeWR61dK6d5ucw2jrydrY4o', 1),
	('Cliente de Prueba',       'cliente@supertico.com', 'KP1ZMGIssxCxZ+lde3Yi9dI5UXihmJZTx5kUW9QzfITqjHU8/YSFpgZiFjpICb4U', 2),
	-- Clientes para las valoraciones de prueba (misma contraseña: Cliente123)
	('María Rodríguez',         'maria@supertico.com',   'KP1ZMGIssxCxZ+lde3Yi9dI5UXihmJZTx5kUW9QzfITqjHU8/YSFpgZiFjpICb4U', 2),
	('José Vargas',             'jose@supertico.com',    'KP1ZMGIssxCxZ+lde3Yi9dI5UXihmJZTx5kUW9QzfITqjHU8/YSFpgZiFjpICb4U', 2),
	('Ana Solís',               'ana@supertico.com',     'KP1ZMGIssxCxZ+lde3Yi9dI5UXihmJZTx5kUW9QzfITqjHU8/YSFpgZiFjpICb4U', 2)
GO

SET IDENTITY_INSERT [dbo].[Categoria] ON
INSERT [dbo].[Categoria] ([CategoriaId], [Nombre], [Descripcion], [ImagenUrl]) VALUES
	(1, 'Frutas y verduras',  'Productos frescos de temporada',         '/images/category-thumb-1.jpg'),
	(2, 'Carnes y pescados',  'Carnes, pollo y mariscos',               '/images/category-thumb-5.jpg'),
	(3, 'Lácteos',            'Leche, quesos y derivados',              '/images/category-thumb-7.jpg'),
	(4, 'Panadería',          'Pan fresco y repostería',                '/images/category-thumb-8.jpg'),
	(5, 'Bebidas',            'Jugos, refrescos y agua',                '/images/category-thumb-3.jpg'),
	(6, 'Abarrotes',          'Granos, pastas y productos básicos',     '/images/category-thumb-4.jpg'),
	(7, 'Snacks y dulces',    'Chocolates, frutos secos y golosinas',   '/images/category-thumb-2.jpg'),
	(8, 'Mascotas',           'Alimento y accesorios para mascotas',    '/images/product-thumb-11.png'),
	(9, 'Limpieza',           'Artículos de limpieza para el hogar',    NULL)
SET IDENTITY_INSERT [dbo].[Categoria] OFF
GO

INSERT [dbo].[Producto] ([CategoriaId], [Nombre], [Descripcion], [Precio], [Existencias], [ImagenUrl]) VALUES
	(1, 'Brócoli',                     'Brócoli fresco, por unidad.',                    850.00,  40, '/images/product-thumb-5.png'),
	(1, 'Tomate',                      'Tomate maduro, bandeja de 4 unidades.',          1200.00, 35, '/images/product-thumb-29.png'),
	(1, 'Chile dulce rojo',            'Bolsa de chiles dulces rojos.',                  1450.00, 20, '/images/product-thumb-4.png'),
	(1, 'Lechuga americana',           'Lechuga fresca, por unidad.',                    700.00,  25, '/images/product-thumb-16.png'),
	(1, 'Limón mandarina',             'Bolsa de limones de 1 kg.',                      1100.00, 3,  '/images/product-thumb-13.png'),
	(1, 'Hongos frescos',              'Bandeja de hongos blancos de 250 g.',            1950.00, 15, '/images/product-thumb-15.png'),
	(2, 'Pescado entero',              'Corvina entera fresca, aprox. 1 kg.',            5800.00, 10, '/images/product-thumb-6.png'),
	(3, 'Queso amarillo',              'Queso amarillo en trozos, 300 g.',               2650.00, 18, '/images/product-thumb-3.png'),
	(4, 'Pan baguette',                'Baguette horneada del día.',                     950.00,  30, '/images/product-thumb-17.png'),
	(4, 'Pan artesanal',               'Pan artesanal con hierbas, 500 g.',              1800.00, 12, '/images/product-thumb-1.png'),
	(5, 'Jugo de naranja',             'Jugo de naranja natural, 1 L.',                  1650.00, 22, '/images/product-thumb-26.png'),
	(5, 'Jugo de frutas mixtas',       'Jugo de frutas en caja, 1 L.',                   1350.00, 28, '/images/product-thumb-7.png'),
	(5, 'Jugo en lata',                'Jugo de frutas en lata, 330 ml.',                650.00,  50, '/images/product-thumb-30.png'),
	(6, 'Pasta corta',                 'Pasta tipo penne, 500 g.',                       890.00,  45, '/images/product-thumb-2.png'),
	(6, 'Arroz 99% grano entero',      'Arroz blanco, 1 kg.',                            1250.00, 60, '/images/product-thumb-12.png'),
	(7, 'Bombones de chocolate',       'Caja de bombones de chocolate, 200 g.',          3200.00, 14, '/images/product-thumb-22.png'),
	(7, 'Pistachos',                   'Pistachos tostados y salados, 150 g.',           2900.00, 4,  '/images/product-thumb-25.png'),
	(8, 'Alimento para perro adulto',  'Alimento seco para perro, 2 kg.',                6500.00, 9,  '/images/product-thumb-11.png'),
	(9, 'Detergente líquido',          'Detergente para ropa, 1 L.',                     2300.00, 0,  NULL)
GO

/* Productos en oferta (el admin los cambia en «Productos e inventario») */
UPDATE [dbo].[Producto] SET [PorcentajeDescuento] = 15 WHERE [Nombre] = 'Tomate';
UPDATE [dbo].[Producto] SET [PorcentajeDescuento] = 10 WHERE [Nombre] = 'Hongos frescos';
UPDATE [dbo].[Producto] SET [PorcentajeDescuento] = 20 WHERE [Nombre] = 'Queso amarillo';
UPDATE [dbo].[Producto] SET [PorcentajeDescuento] = 25 WHERE [Nombre] = 'Jugo de frutas mixtas';
UPDATE [dbo].[Producto] SET [PorcentajeDescuento] = 30 WHERE [Nombre] = 'Bombones de chocolate';
UPDATE [dbo].[Producto] SET [PorcentajeDescuento] = 10 WHERE [Nombre] = 'Alimento para perro adulto';
GO

/* Valoraciones de prueba de los clientes */
INSERT [dbo].[Valoracion] ([ProductoId], [UsuarioId], [Puntuacion], [Comentario])
SELECT P.ProductoId, U.UsuarioId, V.Puntuacion, V.Comentario
FROM (VALUES
	('Brócoli',                    'maria@supertico.com', 5, 'Muy fresco, llegó en excelente estado.'),
	('Brócoli',                    'jose@supertico.com',  4, 'Buen tamaño y buen precio.'),
	('Brócoli',                    'ana@supertico.com',   5, NULL),
	('Tomate',                     'maria@supertico.com', 4, 'Bien maduros, ideales para salsa.'),
	('Tomate',                     'ana@supertico.com',   3, 'Uno venía un poco golpeado.'),
	('Chile dulce rojo',           'jose@supertico.com',  5, NULL),
	('Lechuga americana',          'ana@supertico.com',   4, 'Fresca y crujiente.'),
	('Hongos frescos',             'maria@supertico.com', 5, 'Perfectos para pasta.'),
	('Hongos frescos',             'jose@supertico.com',  4, NULL),
	('Pescado entero',             'jose@supertico.com',  5, 'La corvina estaba muy fresca.'),
	('Queso amarillo',             'maria@supertico.com', 5, 'El mejor queso para el gallo pinto.'),
	('Queso amarillo',             'ana@supertico.com',   4, NULL),
	('Queso amarillo',             'jose@supertico.com',  5, NULL),
	('Pan baguette',               'ana@supertico.com',   5, 'Recién horneado, crujiente por fuera.'),
	('Pan baguette',               'maria@supertico.com', 4, NULL),
	('Pan artesanal',              'jose@supertico.com',  4, 'Rico, aunque un poco pequeño.'),
	('Jugo de naranja',            'maria@supertico.com', 5, 'Sabe a naranja recién exprimida.'),
	('Jugo de naranja',            'jose@supertico.com',  4, NULL),
	('Jugo de frutas mixtas',      'ana@supertico.com',   4, NULL),
	('Jugo en lata',               'jose@supertico.com',  3, 'Muy dulce para mi gusto.'),
	('Pasta corta',                'ana@supertico.com',   4, NULL),
	('Arroz 99% grano entero',     'maria@supertico.com', 5, 'Grano entero de verdad.'),
	('Arroz 99% grano entero',     'jose@supertico.com',  5, NULL),
	('Arroz 99% grano entero',     'ana@supertico.com',   4, NULL),
	('Bombones de chocolate',      'maria@supertico.com', 5, 'Excelente para regalar.'),
	('Bombones de chocolate',      'ana@supertico.com',   5, NULL),
	('Pistachos',                  'jose@supertico.com',  4, 'Bien tostados.'),
	('Alimento para perro adulto', 'ana@supertico.com',   5, 'A mi perro le encanta.'),
	('Alimento para perro adulto', 'jose@supertico.com',  4, NULL)
) AS V (Producto, Correo, Puntuacion, Comentario)
INNER JOIN [dbo].[Producto] P ON P.Nombre = V.Producto
INNER JOIN [dbo].[Usuario] U ON U.Correo = V.Correo;
GO

/* #####################################################################
   02_SP_Base.sql - Inicio de sesión y bitácora de errores
   ##################################################################### */

/* =====================================================================
   SúperTico - Procedimientos base (Justin)
   Inicio de sesión y bitácora de errores.
   Convención: sp_Entidad_Accion. Se puede ejecutar varias veces.
   ===================================================================== */

USE [SuperTico_BD]
GO

/* CU-02: devuelve el usuario por correo (activo o no) con su rol.
   La contraseña se compara en la API contra el hash, por eso se devuelve. */
CREATE OR ALTER PROCEDURE [dbo].[sp_Usuario_ConsultarPorCorreo]
	@Correo		varchar(150)
AS
BEGIN

	SELECT	U.UsuarioId,
			U.NombreUsuario,
			U.Correo,
			U.Contrasena,
			U.RolId,
			R.Nombre AS NombreRol,
			U.Activo
	FROM	dbo.Usuario U
	INNER JOIN dbo.Rol R ON R.RolId = U.RolId
	WHERE	U.Correo = @Correo

END
GO

/* Registro de errores: lo usa el middleware de la API y el ErrorController de la WEB */
CREATE OR ALTER PROCEDURE [dbo].[sp_BitacoraError_Registrar]
	@Origen		varchar(20),
	@Ruta		varchar(300),
	@Mensaje	varchar(max),
	@Detalle	varchar(max),
	@UsuarioId	int
AS
BEGIN

	INSERT INTO dbo.BitacoraError(Origen,Ruta,Mensaje,Detalle,UsuarioId)
	VALUES(@Origen,@Ruta,@Mensaje,@Detalle,@UsuarioId)

END
GO

/* #####################################################################
   03_SP_AdminCatalogo.sql - Administración de categorías y productos (CU-10, CU-11)
   ##################################################################### */

USE [SuperTico_BD];
GO

CREATE OR ALTER PROCEDURE dbo.sp_Categoria_AdminListar
    @Id int = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT CategoriaId, Nombre, Descripcion
    FROM dbo.Categoria
    WHERE @Id IS NULL OR CategoriaId = @Id
    ORDER BY Nombre, CategoriaId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Categoria_AdminGuardar
    @Id int = NULL,
    @Nombre varchar(100),
    @Descripcion varchar(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Id IS NULL
    BEGIN
        INSERT INTO dbo.Categoria (Nombre, Descripcion)
        VALUES (@Nombre, @Descripcion);
    END
    ELSE
    BEGIN
        UPDATE dbo.Categoria
        SET Nombre = @Nombre, Descripcion = @Descripcion
        WHERE CategoriaId = @Id;
    END;

    SELECT @@ROWCOUNT;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Categoria_AdminEliminar
    @Id int
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM dbo.Categoria
    WHERE CategoriaId = @Id;

    SELECT @@ROWCOUNT;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Producto_AdminListar
    @Id int = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT p.ProductoId, p.CategoriaId, p.Nombre, p.Descripcion,
           p.Precio, p.Existencias, p.ImagenUrl, p.Activo,
           p.PorcentajeDescuento,
           dbo.fn_Producto_PrecioFinal(p.Precio, p.PorcentajeDescuento) AS PrecioFinal,
           c.Nombre AS CategoriaNombre
    FROM dbo.Producto AS p
    INNER JOIN dbo.Categoria AS c ON c.CategoriaId = p.CategoriaId
    WHERE @Id IS NULL OR p.ProductoId = @Id
    ORDER BY p.Nombre, p.ProductoId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Producto_AdminGuardar
    @Id int = NULL,
    @CategoriaId int,
    @Nombre varchar(150),
    @Descripcion varchar(500) = NULL,
    @Precio decimal(10,2),
    @Existencias int,
    @ImagenUrl varchar(300) = NULL,
    @PorcentajeDescuento tinyint = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF @Id IS NULL
    BEGIN
        INSERT INTO dbo.Producto
            (CategoriaId, Nombre, Descripcion, Precio, Existencias, ImagenUrl, Activo, PorcentajeDescuento)
        VALUES
            (@CategoriaId, @Nombre, @Descripcion, @Precio, @Existencias, @ImagenUrl, 1, ISNULL(@PorcentajeDescuento, 0));
    END
    ELSE
    BEGIN
        UPDATE dbo.Producto
        SET CategoriaId = @CategoriaId,
            Nombre = @Nombre,
            Descripcion = @Descripcion,
            Precio = @Precio,
            Existencias = @Existencias,
            ImagenUrl = @ImagenUrl,
            PorcentajeDescuento = ISNULL(@PorcentajeDescuento, 0)
        WHERE ProductoId = @Id;
    END;

    SELECT @@ROWCOUNT;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Producto_AdminCambiarEstado
    @Id int,
    @Activo bit
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Producto
    SET Activo = @Activo
    WHERE ProductoId = @Id;

    SELECT @@ROWCOUNT;
END;
GO

/* #####################################################################
   04_SP_Cuentas.sql - Registro, recuperación y cambio de contraseña
   ##################################################################### */

/* =====================================================================
   SúperTico - Procedimientos de cuentas
   Registro de usuarios, recuperación y cambio de contraseña.
   Convención: sp_Entidad_Accion. Se puede ejecutar varias veces.
   ===================================================================== */

USE [SuperTico_BD]
GO

/* CU-01: registra un usuario nuevo con el rol Cliente.
   Si el correo ya existe no inserta nada y la API recibe 0 filas afectadas. */
CREATE OR ALTER PROCEDURE [dbo].[sp_Usuario_Registrar]
	@NombreUsuario	varchar(50),
	@Correo			varchar(150),
	@Contrasena		varchar(256)
AS
BEGIN

	DECLARE @RolCliente INT = (SELECT RolId FROM dbo.Rol WHERE Nombre = 'Cliente')

	IF NOT EXISTS(
		SELECT	1 FROM dbo.Usuario
		WHERE	Correo = @Correo)
	BEGIN

		INSERT INTO dbo.Usuario(NombreUsuario,Correo,Contrasena,RolId)
		VALUES(@NombreUsuario,@Correo,@Contrasena,@RolCliente)

	END
END
GO

/* CU-04 y CU-05: guarda el hash de la contraseña nueva de un usuario activo. */
CREATE OR ALTER PROCEDURE [dbo].[sp_Usuario_ActualizarContrasena]
	@UsuarioId		int,
	@Contrasena		varchar(256)
AS
BEGIN

	UPDATE	dbo.Usuario
	SET		Contrasena = @Contrasena
	WHERE	UsuarioId = @UsuarioId
		AND Activo = 1

END
GO

/* #####################################################################
   05_SP_Catalogo.sql - Catálogo público (CU-06)
   ##################################################################### */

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

/* #####################################################################
   06_SP_Carrito.sql - Carrito de compras (CU-07)
   ##################################################################### */

USE [SuperTico_BD]
GO

CREATE OR ALTER PROCEDURE dbo.sp_Carrito_Consultar
    @UsuarioId int
AS
BEGIN
    SET NOCOUNT ON;

    -- Precio = precio con descuento (lo que se cobra al confirmar); PrecioOriginal, para mostrarlo tachado
    SELECT p.ProductoId, p.Nombre,
           dbo.fn_Producto_PrecioFinal(p.Precio, p.PorcentajeDescuento) AS Precio,
           p.Precio AS PrecioOriginal, p.PorcentajeDescuento,
           p.ImagenUrl, p.Existencias, p.Activo, d.Cantidad
    FROM dbo.CarritoDetalle AS d
    INNER JOIN dbo.Producto AS p ON p.ProductoId = d.ProductoId
    WHERE d.CarritoId = (
        SELECT TOP (1) CarritoId FROM dbo.Carrito
        WHERE UsuarioId = @UsuarioId ORDER BY CarritoId
    )
    ORDER BY p.Nombre, p.ProductoId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Carrito_Guardar
    @UsuarioId int,
    @ProductoId int,
    @Cantidad int,
    @Sumar bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRANSACTION;

    DECLARE @UsuarioActivo bit;
    SELECT @UsuarioActivo = Activo
    FROM dbo.Usuario WITH (UPDLOCK, HOLDLOCK)
    WHERE UsuarioId = @UsuarioId;

    IF ISNULL(@UsuarioActivo, 0) = 0 OR @Cantidad <= 0
    BEGIN
        ROLLBACK TRANSACTION;
        SELECT N'Revise el usuario y la cantidad ingresada.';
        RETURN;
    END;

    DECLARE @CarritoId int;
    SELECT TOP (1) @CarritoId = CarritoId
    FROM dbo.Carrito WHERE UsuarioId = @UsuarioId ORDER BY CarritoId;

    DECLARE @CantidadActual int = 0;
    SELECT @CantidadActual = Cantidad FROM dbo.CarritoDetalle
    WHERE CarritoId = @CarritoId AND ProductoId = @ProductoId;

    IF @Sumar = 0 AND @CantidadActual = 0
    BEGIN
        ROLLBACK TRANSACTION;
        SELECT N'El producto ya no está en el carrito.';
        RETURN;
    END;

    DECLARE @NuevaCantidad bigint = @Cantidad;
    IF @Sumar = 1 SET @NuevaCantidad = @NuevaCantidad + @CantidadActual;

    DECLARE @Existencias int, @Activo bit;
    SELECT @Existencias = Existencias, @Activo = Activo
    FROM dbo.Producto WITH (HOLDLOCK)
    WHERE ProductoId = @ProductoId;

    IF ISNULL(@Activo, 0) = 0
    BEGIN
        ROLLBACK TRANSACTION;
        SELECT N'El producto ya no está disponible.';
        RETURN;
    END;

    IF @NuevaCantidad > @Existencias
    BEGIN
        ROLLBACK TRANSACTION;
        SELECT N'La cantidad supera las existencias disponibles.';
        RETURN;
    END;

    IF @CarritoId IS NULL
    BEGIN
        INSERT INTO dbo.Carrito (UsuarioId) VALUES (@UsuarioId);
        SET @CarritoId = CONVERT(int, SCOPE_IDENTITY());
    END;

    IF @CantidadActual = 0
        INSERT INTO dbo.CarritoDetalle (CarritoId, ProductoId, Cantidad)
        VALUES (@CarritoId, @ProductoId, CONVERT(int, @NuevaCantidad));
    ELSE
        UPDATE dbo.CarritoDetalle SET Cantidad = CONVERT(int, @NuevaCantidad)
        WHERE CarritoId = @CarritoId AND ProductoId = @ProductoId;

    COMMIT TRANSACTION;
    SELECT CAST(NULL AS nvarchar(200));
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Carrito_Eliminar
    @UsuarioId int,
    @ProductoId int
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRANSACTION;

    DECLARE @Usuario int;
    SELECT @Usuario = UsuarioId FROM dbo.Usuario WITH (UPDLOCK, HOLDLOCK)
    WHERE UsuarioId = @UsuarioId;

    DELETE FROM dbo.CarritoDetalle
    WHERE ProductoId = @ProductoId AND CarritoId = (
        SELECT TOP (1) CarritoId FROM dbo.Carrito
        WHERE UsuarioId = @UsuarioId ORDER BY CarritoId
    );

    COMMIT TRANSACTION;
END;
GO

/* #####################################################################
   07_SP_Pedidos.sql - Confirmar, consultar y cancelar pedidos (CU-08)
   ##################################################################### */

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

/* #####################################################################
   08_SP_MisPedidos.sql - Mis pedidos (CU-09)
   ##################################################################### */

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

/* #####################################################################
   09_SP_AdminPedidos.sql - Gestionar pedidos (CU-12)
   ##################################################################### */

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

/* #####################################################################
   10_SP_AdminUsuarios.sql - Administrar usuarios y Mi perfil (CU-13)
   ##################################################################### */

/* =====================================================================
   SúperTico - Procedimientos de administración de usuarios y perfil
   CU-13: listar usuarios, cambiar rol y activar o desactivar.
   Mi perfil: consultar y actualizar los datos personales.
   Convención: sp_Entidad_Accion. Se puede ejecutar varias veces.
   ===================================================================== */

USE [SuperTico_BD]
GO

/* CU-13: lista todos los usuarios con su rol, del nombre A a la Z. */
CREATE OR ALTER PROCEDURE [dbo].[sp_AdminUsuario_Listar]
AS
BEGIN

	SELECT	U.UsuarioId,
			U.NombreUsuario,
			U.Correo,
			U.RolId,
			R.Nombre AS NombreRol,
			U.FechaRegistro,
			U.Activo
	FROM	dbo.Usuario U
	INNER JOIN dbo.Rol R ON R.RolId = U.RolId
	ORDER BY U.NombreUsuario, U.UsuarioId

END
GO

/* CU-13: cambia el rol de un usuario.
   Devuelve Mensaje NULL si se aplicó; si no, el motivo.
   Reglas: el administrador no cambia su propio rol y siempre queda al menos un administrador activo. */
CREATE OR ALTER PROCEDURE [dbo].[sp_AdminUsuario_CambiarRol]
	@UsuarioId		int,
	@RolId			int,
	@AdminId		int
AS
BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @RolAdministrador INT = (SELECT RolId FROM dbo.Rol WHERE Nombre = 'Administrador')
	DECLARE @RolActual INT
	DECLARE @Activo BIT

	IF @UsuarioId = @AdminId
	BEGIN
		SELECT N'No puede cambiar su propio rol.' AS Mensaje
		RETURN
	END

	IF NOT EXISTS(SELECT 1 FROM dbo.Rol WHERE RolId = @RolId)
	BEGIN
		SELECT N'Seleccione un rol válido.' AS Mensaje
		RETURN
	END

	BEGIN TRANSACTION

	SELECT	@RolActual = RolId,
			@Activo = Activo
	FROM	dbo.Usuario WITH (UPDLOCK, HOLDLOCK)
	WHERE	UsuarioId = @UsuarioId

	IF @RolActual IS NULL
	BEGIN
		ROLLBACK TRANSACTION
		SELECT N'El usuario no existe.' AS Mensaje
		RETURN
	END

	/* Se bloquean los administradores activos para que dos cambios simultáneos no dejen el sistema sin ninguno */
	IF @RolActual = @RolAdministrador AND @RolId <> @RolAdministrador AND @Activo = 1
		AND NOT EXISTS(
			SELECT	1 FROM dbo.Usuario WITH (UPDLOCK, HOLDLOCK)
			WHERE	RolId = @RolAdministrador
				AND Activo = 1
				AND UsuarioId <> @UsuarioId)
	BEGIN
		ROLLBACK TRANSACTION
		SELECT N'Debe quedar al menos un administrador activo.' AS Mensaje
		RETURN
	END

	UPDATE	dbo.Usuario
	SET		RolId = @RolId
	WHERE	UsuarioId = @UsuarioId

	COMMIT TRANSACTION

	SELECT CAST(NULL AS nvarchar(200)) AS Mensaje

END
GO

/* CU-13: activa o desactiva un usuario. Los inactivos no pueden iniciar sesión.
   Devuelve Mensaje NULL si se aplicó; si no, el motivo.
   Reglas: el administrador no se desactiva a sí mismo y siempre queda al menos un administrador activo. */
CREATE OR ALTER PROCEDURE [dbo].[sp_AdminUsuario_CambiarEstado]
	@UsuarioId		int,
	@Activo			bit,
	@AdminId		int
AS
BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @RolAdministrador INT = (SELECT RolId FROM dbo.Rol WHERE Nombre = 'Administrador')
	DECLARE @RolActual INT
	DECLARE @ActivoActual BIT

	IF @UsuarioId = @AdminId
	BEGIN
		SELECT N'No puede desactivar su propia cuenta.' AS Mensaje
		RETURN
	END

	BEGIN TRANSACTION

	SELECT	@RolActual = RolId,
			@ActivoActual = Activo
	FROM	dbo.Usuario WITH (UPDLOCK, HOLDLOCK)
	WHERE	UsuarioId = @UsuarioId

	IF @RolActual IS NULL
	BEGIN
		ROLLBACK TRANSACTION
		SELECT N'El usuario no existe.' AS Mensaje
		RETURN
	END

	IF @RolActual = @RolAdministrador AND @Activo = 0 AND @ActivoActual = 1
		AND NOT EXISTS(
			SELECT	1 FROM dbo.Usuario WITH (UPDLOCK, HOLDLOCK)
			WHERE	RolId = @RolAdministrador
				AND Activo = 1
				AND UsuarioId <> @UsuarioId)
	BEGIN
		ROLLBACK TRANSACTION
		SELECT N'Debe quedar al menos un administrador activo.' AS Mensaje
		RETURN
	END

	UPDATE	dbo.Usuario
	SET		Activo = @Activo
	WHERE	UsuarioId = @UsuarioId

	COMMIT TRANSACTION

	SELECT CAST(NULL AS nvarchar(200)) AS Mensaje

END
GO

/* Mi perfil: devuelve los datos del usuario con su rol (mismas columnas que sp_Usuario_ConsultarPorCorreo). */
CREATE OR ALTER PROCEDURE [dbo].[sp_Usuario_ConsultarPorId]
	@UsuarioId		int
AS
BEGIN

	SELECT	U.UsuarioId,
			U.NombreUsuario,
			U.Correo,
			U.Contrasena,
			U.RolId,
			R.Nombre AS NombreRol,
			U.FechaRegistro,
			U.Activo
	FROM	dbo.Usuario U
	INNER JOIN dbo.Rol R ON R.RolId = U.RolId
	WHERE	U.UsuarioId = @UsuarioId

END
GO

/* Mi perfil: actualiza el nombre y el correo de un usuario activo.
   Si el correo ya lo usa otra cuenta no actualiza nada y la API recibe 0 filas afectadas. */
CREATE OR ALTER PROCEDURE [dbo].[sp_Usuario_ActualizarPerfil]
	@UsuarioId		int,
	@NombreUsuario	varchar(50),
	@Correo			varchar(150)
AS
BEGIN

	IF NOT EXISTS(
		SELECT	1 FROM dbo.Usuario
		WHERE	Correo = @Correo
			AND UsuarioId <> @UsuarioId)
	BEGIN

		UPDATE	dbo.Usuario
		SET		NombreUsuario = @NombreUsuario,
				Correo = @Correo
		WHERE	UsuarioId = @UsuarioId
			AND Activo = 1

	END
END
GO

/* #####################################################################
   11_SP_Valoraciones.sql - Valoraciones de productos
   ##################################################################### */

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

/* #####################################################################
   99_Datos_Prueba_Pedidos.sql - Pedidos de prueba en cada estado
   ##################################################################### */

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
