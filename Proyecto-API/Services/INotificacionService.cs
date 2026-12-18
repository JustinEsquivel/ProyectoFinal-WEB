namespace ProyectoFinal_API.Services
{
    /// <summary>
    /// Envía notificaciones en tiempo real (SignalR) sobre los pedidos.
    /// Cada aviso también actualiza el contador de pedidos pendientes del administrador.
    /// </summary>
    public interface INotificacionService
    {
        /// <summary>Avisa a los administradores que entró un pedido nuevo (CU-08).</summary>
        Task NotificarNuevoPedidoAsync(int pedidoId, string cliente, decimal total);

        /// <summary>
        /// Avisa al cliente que su pedido cambió de estado (CU-12).
        /// Uso desde otro controlador: await _notificacion.NotificarCambioEstadoAsync(usuarioId, pedidoId, "Listo para retiro");
        /// </summary>
        Task NotificarCambioEstadoAsync(int usuarioId, int pedidoId, string estado);

        /// <summary>Avisa a los administradores que un cliente canceló su pedido (CU-09).</summary>
        Task NotificarCancelacionClienteAsync(int pedidoId, string cliente);

        /// <summary>Avisa al usuario que su cuenta fue desactivada, para cerrarle la sesión al instante (CU-13).</summary>
        Task NotificarCuentaDesactivadaAsync(int usuarioId);
    }
}
