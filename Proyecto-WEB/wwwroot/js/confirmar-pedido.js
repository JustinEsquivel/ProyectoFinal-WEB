/**
 * Confirmar pedido (CU-08)
 * - Valida la fecha de retiro mientras se escribe (de hoy a los próximos 7 días) y muestra el día en texto.
 *   Después de la hora de cierre del supermercado, el retiro es a partir de mañana.
 * - Antes de enviar, muestra una ventana de confirmación con el total y la fecha.
 * - Desactiva el botón al enviar para que el pedido no se registre dos veces.
 */
(function () {
    const formulario = document.getElementById('formConfirmarPedido');
    if (!formulario) return;

    const campoFecha = document.getElementById('FechaRetiro');
    const textoFecha = document.getElementById('textoFechaRetiro');
    const modalFecha = document.getElementById('modalFechaRetiro');
    const btnEnviar = document.getElementById('btnEnviarPedido');
    const modal = new bootstrap.Modal(document.getElementById('modalConfirmarPedido'));

    /** Convierte "yyyy-mm-dd" en una fecha local (sin el desfase de zona horaria de new Date("yyyy-mm-dd")). */
    function leerFecha(valor) {
        if (!valor) return null;
        const [anio, mes, dia] = valor.split('-').map(Number);
        return new Date(anio, mes - 1, dia);
    }

    function hoy() {
        const ahora = new Date();
        return new Date(ahora.getFullYear(), ahora.getMonth(), ahora.getDate());
    }

    function formatearFecha(fecha) {
        const texto = fecha.toLocaleDateString('es-CR', { weekday: 'long', day: 'numeric', month: 'long' });
        return texto.charAt(0).toUpperCase() + texto.slice(1);
    }

    /** Devuelve el mensaje de error de la fecha, o null si es válida. */
    function validarFecha() {
        const fecha = leerFecha(campoFecha.value);
        const minima = leerFecha(campoFecha.min);
        const maxima = leerFecha(campoFecha.max);

        if (!fecha) return 'Seleccione la fecha de retiro.';
        if (fecha < minima && campoFecha.dataset.yaCerro === 'true' && fecha.getTime() === hoy().getTime())
            return 'El supermercado cierra a las ' + campoFecha.dataset.horaCierre + '. Elija a partir de mañana.';
        if (fecha < minima) return 'La fecha de retiro no puede ser anterior a hoy.';
        if (fecha > maxima) return 'Solo puede programar el retiro en los próximos 7 días.';
        return null;
    }

    function actualizarFecha() {
        const error = validarFecha();

        campoFecha.classList.toggle('is-invalid', error !== null);
        campoFecha.classList.toggle('is-valid', error === null);
        textoFecha.classList.toggle('text-danger', error !== null);
        textoFecha.textContent = error ?? 'Retiro: ' + formatearFecha(leerFecha(campoFecha.value));

        return error === null;
    }

    campoFecha.addEventListener('input', actualizarFecha);
    campoFecha.addEventListener('change', actualizarFecha);

    formulario.addEventListener('submit', function (evento) {
        evento.preventDefault();

        if (!actualizarFecha()) {
            campoFecha.focus();
            return;
        }

        modalFecha.textContent = formatearFecha(leerFecha(campoFecha.value));
        modal.show();
    });

    btnEnviar.addEventListener('click', function () {
        btnEnviar.disabled = true;
        btnEnviar.innerHTML = '<span class="spinner-border spinner-border-sm me-2" aria-hidden="true"></span>Confirmando...';
        document.getElementById('btnConfirmarPedido').disabled = true;

        // submit() nativo no vuelve a disparar el evento "submit", así que no se abre otra vez la ventana
        formulario.submit();
    });

    actualizarFecha();
})();
