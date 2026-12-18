using System.Data;
using System.Security.Claims;
using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using ProyectoFinal_API.Models;
using ProyectoFinal_API.Services;

namespace ProyectoFinal_API.Controllers;

[ApiController]
[Authorize(Roles = "Cliente")]
[Route("api/[controller]")]
public class MisPedidosController(IConfiguration configuration, INotificacionService notificaciones) : ControllerBase
{
    #region Consultas del cliente

    /// <summary>Lista los pedidos del cliente del más reciente al más antiguo.</summary>
    [HttpGet("Listar")]
    public async Task<IActionResult> Listar()
    {
        using var conexion = new SqlConnection(configuration.GetConnectionString("DefaultConnection"));
        var pedidos = await conexion.QueryAsync("dbo.sp_MisPedidos_Listar", Parametros(),
            commandType: CommandType.StoredProcedure);
        return Ok(pedidos);
    }

    /// <summary>Consulta el detalle del pedido.</summary>
    [HttpGet("Detalle/{id:int}")]
    public async Task<IActionResult> Detalle(int id)
    {
        using var conexion = new SqlConnection(configuration.GetConnectionString("DefaultConnection"));
        using var datos = await conexion.QueryMultipleAsync("dbo.sp_Pedido_ConsultarDetalle",
            Parametros(id), commandType: CommandType.StoredProcedure);
        var pedido = await datos.ReadSingleOrDefaultAsync<PedidoResponse>();
        if (pedido == null)
            return NotFound("El pedido no existe.");

        return Ok(new PedidoDetalleResponse
        {
            Pedido = pedido,
            Lineas = (await datos.ReadAsync<PedidoLineaResponse>()).ToList()
        });
    }

    /// <summary>Prepara los parámetros con el ID del cliente.</summary>
    private DynamicParameters Parametros(int? id = null)
    {
        var parametros = new DynamicParameters();
        parametros.Add("@UsuarioId", int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!));
        if (id.HasValue)
            parametros.Add("@PedidoId", id.Value);
        return parametros;
    }

    #endregion

    #region Cancelación

    /// <summary>Cancela el pedido si sigue pendiente.</summary>
    [HttpPut("Cancelar/{id:int}")]
    public async Task<IActionResult> Cancelar(int id)
    {
        using var conexion = new SqlConnection(configuration.GetConnectionString("DefaultConnection"));
        var resultado = await conexion.QuerySingleAsync<ResultadoCancelacion>("dbo.sp_Pedido_Cancelar",
            Parametros(id), commandType: CommandType.StoredProcedure);
        if (resultado.UsuarioId == null)
            return NotFound("El pedido no existe.");
        if (resultado.Mensaje != null)
            return Conflict(resultado.Mensaje);

        await notificaciones.NotificarCancelacionClienteAsync(id, User.FindFirstValue(ClaimTypes.Name) ?? "");
        return NoContent();
    }

    #endregion
}
