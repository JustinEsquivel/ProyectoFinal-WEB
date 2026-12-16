/* SúperTico - filtros del catálogo (Home/Index)
   - Al cambiar categoría, orden u "Solo ofertas" se aplica el filtro sin presionar el botón.
   - No envía los campos vacíos, para que la dirección quede limpia y se pueda compartir.
   - Valida la cantidad antes de agregar al carrito. */
(function () {
    "use strict";

    const formulario = document.getElementById("formFiltros");

    if (formulario) {
        const campo = formulario.elements.busqueda;
        const conteo = document.querySelector("#conteoCatalogo");
        const resultados = document.querySelector("#resultadosCatalogo");
        let espera, solicitud;

        campo.addEventListener("input", () => {
            clearTimeout(espera);
            solicitud?.abort();
            espera = setTimeout(buscar, 300);
        });

        function buscar() {
            solicitud = new AbortController();
            const url = new URL(formulario.action);
            url.search = new URLSearchParams(new FormData(formulario));
            const termino = campo.value.trim();
            conteo.textContent = "Buscando…";
            fetch(url, {
                headers: { "X-Requested-With": "XMLHttpRequest" },
                signal: solicitud.signal
            }).then(async respuesta => {
                if (!respuesta.ok) throw new Error();
                const plantilla = document.createElement("template");
                plantilla.innerHTML = await respuesta.text();
                const total = plantilla.content.querySelector("[data-total]").dataset.total;
                resultados.replaceChildren(plantilla.content);
                validarCantidades(resultados);
                conteo.textContent = total + (total === "1" ? " producto" : " productos")
                    + (termino ? " para «" + termino + "»" : "")
                    + " · " + formulario.elements.orden.selectedOptions[0].textContent;
                document.querySelector("#limpiarFiltros").hidden = !termino &&
                    !formulario.elements.categoriaId.value && !formulario.elements.ofertas.checked &&
                    formulario.elements.orden.value === "nombre";
                history.replaceState(null, "", url);
            }).catch(error => {
                if (error.name !== "AbortError")
                    conteo.textContent = "No se pudo buscar. Se conservan los resultados anteriores.";
            });
        }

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

    validarCantidades(document);

    function validarCantidades(contenedor) {
        // Cantidad válida en las tarjetas (entre 1 y las existencias)
        contenedor.querySelectorAll(".product-item form").forEach(function (form) {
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
    }
})();
