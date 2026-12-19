// Valoración del producto (Home/Detalle):
// - "Editar mi valoración" muestra el formulario y "Cancelar" lo vuelve a ocultar.
// - El botón de guardar solo se activa si hay estrellas y algo cambió respecto a lo publicado.
// - Contador de caracteres del comentario y botón desactivado al enviar (evita doble envío).
(function () {
    const form = document.getElementById("formValoracion");
    if (!form) return;

    const tarjeta = document.getElementById("miValoracion");
    const btnEditar = document.getElementById("btnEditarValoracion");
    const btnCancelar = document.getElementById("btnCancelarValoracion");
    const btnGuardar = document.getElementById("btnGuardarValoracion");
    const comentario = document.getElementById("comentario");
    const contador = document.getElementById("contadorComentario");

    const original = {
        puntuacion: form.dataset.puntuacion || "",
        comentario: (form.dataset.comentario || "").trim()
    };

    const estrellaElegida = () => form.querySelector('input[name="Puntuacion"]:checked')?.value || "";

    function actualizar() {
        contador.textContent = comentario.value.length;
        const puntuacion = estrellaElegida();
        const cambio = puntuacion !== original.puntuacion || comentario.value.trim() !== original.comentario;
        btnGuardar.disabled = !puntuacion || !cambio;
    }

    function restaurar() {
        form.querySelectorAll('input[name="Puntuacion"]').forEach(r => r.checked = r.value === original.puntuacion);
        comentario.value = original.comentario;
        actualizar();
    }

    btnEditar?.addEventListener("click", () => {
        tarjeta.classList.add("d-none");
        form.classList.remove("d-none");
        comentario.focus();
    });

    btnCancelar?.addEventListener("click", () => {
        restaurar();
        form.classList.add("d-none");
        tarjeta.classList.remove("d-none");
    });

    form.addEventListener("change", actualizar);
    comentario.addEventListener("input", actualizar);

    form.addEventListener("submit", () => {
        btnGuardar.disabled = true;
        btnGuardar.innerHTML = '<span class="spinner-border spinner-border-sm me-2"></span>Revisando…';
    });

    actualizar();
})();
