using Dapper;
using Microsoft.AspNetCore.SignalR;
using Microsoft.Data.SqlClient;
using ProyectoFinal_API.Hubs;

namespace ProyectoFinal_API.Services
{
    public class NotificacionService(IHubContext<NotificacionHub> _hub, IConfiguration _configuration) : INotificacionService
    {
        public async Task NotificarNuevoPedidoAsync(int pedidoId, string cliente, decimal total)
        {
            await _hub.Clients.Group(NotificacionHub.GrupoAdministradores)
                .SendAsync("NuevoPedido", new { pedidoId, cliente, total });

            await ActualizarPendientesAsync();
        }

        public async Task NotificarCambioEstadoAsync(int usuarioId, int pedidoId, string estado)
        {
            await _hub.Clients.Group(NotificacionHub.GrupoUsuario(usuarioId))
                .SendAsync("EstadoPedidoActualizado", new { pedidoId, estado });

            await ActualizarPendientesAsync();
        }

        public async Task NotificarCancelacionClienteAsync(int pedidoId, string cliente)
        {
            await _hub.Clients.Group(NotificacionHub.GrupoAdministradores)
                .SendAsync("PedidoCancelado", new { pedidoId, cliente });

            await ActualizarPendientesAsync();
        }

        public async Task NotificarCuentaDesactivadaAsync(int usuarioId)
        {
            await _hub.Clients.Group(NotificacionHub.GrupoUsuario(usuarioId))
                .SendAsync("CuentaDesactivada");
        }

        /// <summary>
        /// Envía a los administradores la cantidad actual de pedidos "Pendiente"
        /// para que el contador del menú quede siempre correcto.
        /// </summary>
        private async Task ActualizarPendientesAsync()
        {
            using var context = new SqlConnection(_configuration.GetValue<string>("ConnectionStrings:DefaultConnection"));

            var pendientes = context.QuerySingle<int>("sp_Pedido_ContarPendientes");

            await _hub.Clients.Group(NotificacionHub.GrupoAdministradores)
                .SendAsync("PendientesActualizados", pendientes);
        }
    }
}
