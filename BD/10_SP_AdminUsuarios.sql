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
