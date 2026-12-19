// Campo de imagen del admin (productos y categorías): elegir o arrastrar un archivo,
// validarlo antes de enviar (tipo y tamaño), mostrar la vista previa y, como alternativa,
// usar una URL. El servidor vuelve a validar todo (AlmacenImagenes.Validar).
(function () {
    const TIPOS = ["image/jpeg", "image/png", "image/webp"];
    const MAXIMO = 2 * 1024 * 1024;

    document.querySelectorAll("[data-campo-imagen]").forEach(campo => {
        const vista = campo.querySelector("[data-vista]");
        const zona = campo.querySelector("[data-zona]");
        const archivo = campo.querySelector("[data-archivo]");
        const texto = campo.querySelector("[data-texto]");
        const error = campo.querySelector("[data-error]");
        const url = campo.querySelector("[data-url]");
        const quitar = campo.querySelector("[data-quitar]");
        const sinImagen = campo.dataset.sinImagen;
        const textoOriginal = texto.textContent;
        let vistaTemporal = null;

        function mostrar(src) {
            if (vistaTemporal) URL.revokeObjectURL(vistaTemporal);
            vistaTemporal = null;
            vista.src = src || sinImagen;
            quitar.classList.toggle("d-none", !src);
        }

        function marcarError(mensaje) {
            error.textContent = mensaje || "";
            zona.classList.toggle("con-error", !!mensaje);
        }

        function usarArchivo(file) {
            if (!file) return;

            if (!TIPOS.includes(file.type)) {
                archivo.value = "";
                return marcarError("Solo se permiten imágenes JPG, PNG o WEBP.");
            }
            if (file.size > MAXIMO) {
                archivo.value = "";
                return marcarError("La imagen no puede pesar más de 2 MB.");
            }

            marcarError("");
            mostrar(null);
            vistaTemporal = URL.createObjectURL(file);
            vista.src = vistaTemporal;
            quitar.classList.remove("d-none");
            texto.textContent = `${file.name} (${Math.round(file.size / 1024)} KB)`;
            zona.classList.add("con-archivo");
        }

        archivo.addEventListener("change", () => usarArchivo(archivo.files[0]));

        // Arrastrar y soltar sobre la zona
        ["dragenter", "dragover"].forEach(evento => zona.addEventListener(evento, e => {
            e.preventDefault();
            zona.classList.add("arrastrando");
        }));
        ["dragleave", "drop"].forEach(evento => zona.addEventListener(evento, e => {
            e.preventDefault();
            zona.classList.remove("arrastrando");
        }));
        zona.addEventListener("drop", e => {
            const file = e.dataTransfer.files[0];
            if (!file) return;
            const lista = new DataTransfer();
            lista.items.add(file);
            archivo.files = lista.files;
            usarArchivo(file);
        });

        // Escribir una URL reemplaza el archivo elegido
        url.addEventListener("change", () => {
            archivo.value = "";
            texto.textContent = textoOriginal;
            zona.classList.remove("con-archivo");
            marcarError("");
            mostrar(url.value.trim());
        });

        quitar.addEventListener("click", () => {
            archivo.value = "";
            url.value = "";
            texto.textContent = textoOriginal;
            zona.classList.remove("con-archivo");
            marcarError("");
            mostrar(null);
        });
    });
})();
