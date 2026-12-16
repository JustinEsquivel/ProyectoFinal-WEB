using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using System.Security.Claims;

namespace ProyectoFinal_API.Hubs
{
    /// <summary>
    /// Hub de notificaciones en tiempo real (SignalR), protegido con el mismo JWT de la API.
    /// El navegador solo escucha: los mensajes los envía el servidor por medio de INotificacionService.
    /// Grupos:
    ///   usuario-{id}     → cada usuario, para avisarle de cambios en sus pedidos
    ///   administradores  → todos los administradores conectados, para avisar de pedidos nuevos
    /// </summary>
    [Authorize]
    public class NotificacionHub : Hub
    {
        public const string GrupoAdministradores = "administradores";

        public static string GrupoUsuario(int usuarioId) => $"usuario-{usuarioId}";

        public override async Task OnConnectedAsync()
        {
            if (int.TryParse(Context.User?.FindFirstValue(ClaimTypes.NameIdentifier), out var usuarioId))
                await Groups.AddToGroupAsync(Context.ConnectionId, GrupoUsuario(usuarioId));

            if (Context.User?.IsInRole("Administrador") == true)
                await Groups.AddToGroupAsync(Context.ConnectionId, GrupoAdministradores);

            await base.OnConnectedAsync();
        }
    }
}
