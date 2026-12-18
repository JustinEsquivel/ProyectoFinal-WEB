const modalPedido = document.querySelector("#modalCancelar");
const cancelarPedido = modalPedido.querySelector("form");
const errorPedido = modalPedido.querySelector("[role=alert]");
const resultadoPedido = document.querySelector("#resultadoPedido");

document.querySelectorAll("[data-cancelar]").forEach(boton => {
    boton.addEventListener("click", () => {
        const id = boton.closest("article").dataset.pedido;
        cancelarPedido.elements.namedItem("id").value = id;
        modalPedido.querySelector("span").textContent = id;
        errorPedido.textContent = resultadoPedido.textContent = "";
        modalPedido.showModal();
    });
});

modalPedido.querySelector("button").onclick = () => modalPedido.close();
modalPedido.oncancel = evento => {
    if (cancelarPedido.querySelector("[type=submit]").disabled) evento.preventDefault();
};

cancelarPedido.onsubmit = evento => {
    evento.preventDefault();
    const datos = new FormData(cancelarPedido);
    const id = datos.get("id");
    const fila = document.querySelector('[data-pedido="' + id + '"]');
    const botones = modalPedido.querySelectorAll("button");
    botones.forEach(boton => boton.disabled = true);
    errorPedido.textContent = "";

    fetch(cancelarPedido.action, { method: "POST", body: datos })
        .then(async respuesta => {
            if (respuesta.redirected || respuesta.status === 401) {
                errorPedido.textContent = "Su sesión expiró. Inicie sesión nuevamente.";
                return;
            }
            if (!respuesta.ok) {
                errorPedido.textContent = [404, 409].includes(respuesta.status)
                    ? await respuesta.text() : "No se pudo cancelar el pedido. Inténtelo nuevamente.";
                return;
            }
            const estado = fila.querySelector("[data-estado]");
            estado.textContent = "Cancelado";
            estado.className = "estado-chip estado-cancelado";
            fila.classList.replace(fila.classList[1], "estado-cancelado");
            fila.querySelector(".pedido-progreso")?.setAttribute("data-paso", "5");
            const pie = fila.querySelector("[data-cancelar]").parentElement;
            fila.querySelector("[data-cancelar]").remove();
            if (!pie.children.length) pie.remove();
            resultadoPedido.textContent = "Se canceló el pedido #" + id + ".";
            fila.after(resultadoPedido);
            modalPedido.close();
        })
        .catch(() => errorPedido.textContent = "Compruebe su conexión y vuelva a intentarlo.")
        .finally(() => botones.forEach(boton => boton.disabled = false));
};
