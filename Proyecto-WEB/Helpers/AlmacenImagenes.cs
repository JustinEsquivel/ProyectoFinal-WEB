namespace ProyectoFinal_WEB.Helpers;

/// <summary>
/// Guarda las imágenes que sube el administrador (productos y categorías) en la carpeta
/// Storage/imagenes, FUERA de wwwroot, para que no se pierdan al publicar el sitio.
/// Program.cs las sirve con un PhysicalFileProvider en la ruta /subidas (como los PDF en clase).
/// </summary>
public class AlmacenImagenes(IWebHostEnvironment env)
{
	public const string RutaPublica = "/subidas";
	public const long TamanoMaximo = 2 * 1024 * 1024; // 2 MB

	private static readonly string[] Extensiones = [".jpg", ".jpeg", ".png", ".webp"];

	/// <summary>Carpeta física donde se guardan las imágenes subidas.</summary>
	public string CarpetaRaiz { get; } = ObtenerCarpeta(env);

	public static string ObtenerCarpeta(IWebHostEnvironment env) =>
		Path.GetFullPath(Path.Combine(env.ContentRootPath, "..", "Storage", "imagenes"));

	/// <summary>Devuelve el motivo por el que el archivo no sirve, o null si es una imagen válida.</summary>
	public static string? Validar(IFormFile archivo)
	{
		if (archivo.Length == 0)
			return "El archivo está vacío.";

		if (archivo.Length > TamanoMaximo)
			return "La imagen no puede pesar más de 2 MB.";

		var extension = Path.GetExtension(archivo.FileName).ToLowerInvariant();
		if (!Extensiones.Contains(extension) || !archivo.ContentType.StartsWith("image/"))
			return "Solo se permiten imágenes JPG, PNG o WEBP.";

		// Revisa la "firma" del archivo para no aceptar algo que solo se renombró a .jpg
		Span<byte> cabecera = stackalloc byte[12];
		using (var stream = archivo.OpenReadStream())
		{
			if (stream.Read(cabecera) < cabecera.Length)
				return "El archivo no es una imagen válida.";
		}

		var esJpg = cabecera[0] == 0xFF && cabecera[1] == 0xD8;
		var esPng = cabecera[0] == 0x89 && cabecera[1] == 0x50 && cabecera[2] == 0x4E && cabecera[3] == 0x47;
		var esWebp = cabecera[0] == 'R' && cabecera[1] == 'I' && cabecera[2] == 'F' && cabecera[3] == 'F'
			&& cabecera[8] == 'W' && cabecera[9] == 'E' && cabecera[10] == 'B' && cabecera[11] == 'P';

		return esJpg || esPng || esWebp ? null : "El archivo no es una imagen válida.";
	}

	/// <summary>Guarda la imagen con un nombre único y devuelve la URL para la base de datos.</summary>
	public async Task<string> Guardar(IFormFile archivo, string subcarpeta)
	{
		var carpeta = Path.Combine(CarpetaRaiz, subcarpeta);
		Directory.CreateDirectory(carpeta);

		var nombre = $"{Guid.NewGuid():N}{Path.GetExtension(archivo.FileName).ToLowerInvariant()}";

		await using var destino = new FileStream(Path.Combine(carpeta, nombre), FileMode.CreateNew);
		await archivo.CopyToAsync(destino);

		return $"{RutaPublica}/{subcarpeta}/{nombre}";
	}

	/// <summary>Borra una imagen subida antes (solo si la URL apunta a /subidas).</summary>
	public void Eliminar(string? url)
	{
		if (string.IsNullOrWhiteSpace(url) || !url.StartsWith(RutaPublica + "/", StringComparison.OrdinalIgnoreCase))
			return;

		var ruta = Path.GetFullPath(Path.Combine(CarpetaRaiz, url[(RutaPublica.Length + 1)..]));

		// Evita borrar algo fuera de la carpeta (por ejemplo con "../")
		if (ruta.StartsWith(CarpetaRaiz + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase) && File.Exists(ruta))
			File.Delete(ruta);
	}
}
