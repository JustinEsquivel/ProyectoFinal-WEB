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

    conexion.start().catch((error) => console.warn('No se pudo conectar a las notificaciones:', error));
})();
