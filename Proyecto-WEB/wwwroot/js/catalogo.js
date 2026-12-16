/* SúperTico - filtros del catálogo (Home/Index)
   - Al cambiar categoría, orden u "Solo ofertas" se aplica el filtro sin presionar el botón.
   - No envía los campos vacíos, para que la dirección quede limpia y se pueda compartir.
   - Valida la cantidad antes de agregar al carrito. */
(function () {
    "use strict";

    const formulario = document.getElementById("formFiltros");

    if (formulario) {
        formulario.querySelectorAll("select, input[type=checkbox]").forEach(function (campo) {
            campo.addEventListener("change", function () {
                formulario.requestSubmit();
            });
        });

        formulario.addEventListener("submit", function () {
            const busqueda = formulario.elements["busqueda"];
            busqueda.value = busqueda.value.trim();

            // Los campos deshabilitados no se envían
            formulario.querySelectorAll("input, select").forEach(function (campo) {
                const vacio = campo.value === "" || (campo.name === "orden" && campo.value === "nombre");
                if (vacio) {
                    campo.disabled = true;
                }
            });

            // Si el usuario vuelve con "Atrás", los campos deben estar activos otra vez
            setTimeout(function () {
                formulario.querySelectorAll("input, select").forEach(function (campo) {
                    campo.disabled = false;
                });
            }, 0);
        });
    }

    // Cantidad válida en las tarjetas (entre 1 y las existencias)
    document.querySelectorAll(".product-item form").forEach(function (form) {
        form.addEventListener("submit", function (evento) {
            const cantidad = form.elements["Cantidad"];
            const valor = Number(cantidad.value);
            const maximo = Number(cantidad.max);

            if (!Number.isInteger(valor) || valor < 1 || valor > maximo) {
                evento.preventDefault();
                cantidad.setCustomValidity("Ingrese una cantidad entre 1 y " + maximo + ".");
                cantidad.reportValidity();
            }
        });

        form.elements["Cantidad"].addEventListener("input", function () {
            this.setCustomValidity("");
        });
    });
})();