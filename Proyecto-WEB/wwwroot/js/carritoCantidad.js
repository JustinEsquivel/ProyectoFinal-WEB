const contenidoCarrito = document.querySelector("#contenidoCarrito");
const avisoCarrito = document.querySelector("#avisoCarrito");

contenidoCarrito.addEventListener("change", evento => {
    if (evento.target.matches("[data-cantidad] input[name=Cantidad]"))
        evento.target.form.requestSubmit();
});

contenidoCarrito.addEventListener("submit", evento => {
    const formulario = evento.target;
    if (!formulario.matches("[data-cantidad]")) return;
    evento.preventDefault();
    if (contenidoCarrito.inert) return;

    const cantidad = formulario.elements.Cantidad;
    const datos = new FormData(formulario);
    contenidoCarrito.inert = true;
    avisoCarrito.textContent = "Actualizando…";
    fetch(formulario.action, {
        method: "POST",
        headers: { "X-Requested-With": "XMLHttpRequest" },
        body: datos
    }).then(async respuesta => {
        if (respuesta.redirected) {
            location.assign(respuesta.url);
            return;
        }
        const texto = await respuesta.text();
        if (!respuesta.ok) {
            cantidad.value = cantidad.defaultValue;
            avisoCarrito.textContent = respuesta.status === 400 && texto
                ? texto : "No se pudo actualizar el carrito.";
            return;
        }
        contenidoCarrito.innerHTML = texto;
        avisoCarrito.textContent = "Carrito actualizado correctamente.";
    }).catch(() => {
        cantidad.value = cantidad.defaultValue;
        avisoCarrito.textContent = "Compruebe su conexión y vuelva a intentarlo.";
    }).finally(() => contenidoCarrito.inert = false);
});
