/**
 * Notificaciones en tiempo real con SignalR (se carga en _Layout solo si hay sesión iniciada).
 * Administrador: contador de pedidos pendientes en el menú y aviso de pedidos nuevos o cancelados.
 * Cliente: aviso cuando su pedido cambia de estado.
 * La configuración (URL del hub, token y rol) viene en los atributos data- de #configNotificaciones.
 */
(function () {
    const config = document.getElementById('configNotificaciones');
    if (!config || typeof signalR === 'undefined') return;

    const esAdministrador = config.dataset.rol === 'Administrador';
    const badge = document.getElementById('badgePedidosPendientes');
    const formatoColones = new Intl.NumberFormat('es-CR', { style: 'currency', currency: 'CRC' });

    /** Muestra el número de pendientes en el menú; se oculta cuando no hay. */
    function actualizarBadge(cantidad) {
        if (!badge) return;
        badge.textContent = cantidad > 99 ? '99+' : cantidad;
        badge.classList.toggle('d-none', cantidad <= 0);
    }

    /** Crea un toast de Bootstrap en la esquina inferior derecha. */
    function mostrarAviso(titulo, mensaje, tipo) {
        const contenedor = document.getElementById('contenedorNotificaciones');
        if (!contenedor) return;

        const toast = document.createElement('div');
        toast.className = 'toast';
        toast.setAttribute('role', 'status');
        toast.setAttribute('aria-live', 'polite');
        toast.innerHTML =
            '<div class="toast-header">' +
            '  <span class="rounded-circle me-2 bg-' + tipo + '" style="width:10px;height:10px;"></span>' +
            '  <strong class="me-auto"></strong>' +
            '  <small>Ahora</small>' +
            '  <button type="button" class="btn-close" data-bs-dismiss="toast" aria-label="Cerrar"></button>' +
            '</div>' +
            '<div class="toast-body"></div>';

        // textContent evita que un nombre con HTML se interprete en la página
        toast.querySelector('strong').textContent = titulo;
        toast.querySelector('.toast-body').textContent = mensaje;

        contenedor.appendChild(toast);
        toast.addEventListener('hidden.bs.toast', () => toast.remove());
        new bootstrap.Toast(toast, { delay: 8000 }).show();
    }

    const conexion = new signalR.HubConnectionBuilder()
        .withUrl(config.dataset.urlHub, { accessTokenFactory: () => config.dataset.token })
        .withAutomaticReconnect()
        .build();

    if (esAdministrador) {
        conexion.on('NuevoPedido', (pedido) => {
            mostrarAviso('Nuevo pedido #' + pedido.pedidoId,
                pedido.cliente + ' realizó un pedido por ' + formatoColones.format(pedido.total) + '.', 'success');
        });

        conexion.on('PedidoCancelado', (pedido) => {
            mostrarAviso('Pedido #' + pedido.pedidoId + ' cancelado',
                pedido.cliente + ' canceló su pedido. Las existencias ya se devolvieron.', 'danger');
        });

        conexion.on('PendientesActualizados', actualizarBadge);

        // Valor inicial del contador; después lo actualiza SignalR
        fetch('/Pedido/ContarPendientes')
            .then((respuesta) => respuesta.ok ? respuesta.json() : 0)
            .then(actualizarBadge)
            .catch(() => actualizarBadge(0));
    } else {
        conexion.on('EstadoPedidoActualizado', (pedido) => {
            const tipo = pedido.estado === 'Cancelado' ? 'danger' : 'success';
            mostrarAviso('Pedido #' + pedido.pedidoId, 'Su pedido ahora está: ' + pedido.estado + '.', tipo);
        });
    }

    /**
     * CU-13: el administrador desactivó esta cuenta. Se muestra un aviso que no se puede cerrar
     * y a los pocos segundos se cierra la sesión (la API ya rechaza el token del usuario).
     */
    function cerrarPorCuentaDesactivada() {
        if (document.getElementById('modalCuentaDesactivada')) return;
        conexion.stop();

        const urlSalida = '/Cuenta/CerrarSesion?motivo=desactivado';
        const segundos = 6;

        const modal = document.createElement('div');
        modal.className = 'modal fade';
        modal.id = 'modalCuentaDesactivada';
        modal.tabIndex = -1;
        modal.setAttribute('aria-labelledby', 'tituloCuentaDesactivada');
        modal.innerHTML =
            '<div class="modal-dialog modal-dialog-centered">' +
            '  <div class="modal-content border-0 shadow-lg rounded-4 text-center p-4">' +
            '    <div class="aviso-icono aviso-icono-peligro mx-auto mb-3" aria-hidden="true">!</div>' +
            '    <h2 class="h4 mb-2" id="tituloCuentaDesactivada">Su usuario fue desactivado</h2>' +
            '    <p class="text-muted mb-4">Un administrador desactivó su cuenta, por lo que la sesión se cerrará.' +
            '      Si cree que es un error, comuníquese con el administrador.</p>' +
            '    <a class="btn btn-primary px-4" href="' + urlSalida + '">Aceptar (<span>' + segundos + '</span>)</a>' +
            '  </div>' +
            '</div>';

        document.body.appendChild(modal);
        new bootstrap.Modal(modal, { backdrop: 'static', keyboard: false }).show();

        let restantes = segundos;
        const contador = modal.querySelector('a span');
        setInterval(() => {
            restantes -= 1;
            if (restantes <= 0) window.location.assign(urlSalida);
            else contador.textContent = restantes;
        }, 1000);
    }

    /** Si el hub rechaza la conexión, puede ser porque la cuenta se desactivó mientras no estaba conectado. */
    function revisarCuentaDesactivada() {
        fetch('/Cuenta/EstadoSesion', { cache: 'no-store', headers: { Accept: 'application/json' } })
            .then((respuesta) => respuesta.ok ? respuesta.json() : null)
            .then((estado) => { if (estado?.desactivado) cerrarPorCuentaDesactivada(); })
            .catch(() => { });
    }

    conexion.on('CuentaDesactivada', cerrarPorCuentaDesactivada);
    conexion.onclose(revisarCuentaDesactivada);

    conexion.start().catch((error) => {
        console.warn('No se pudo conectar a las notificaciones:', error);
        revisarCuentaDesactivada();
    });
})();
