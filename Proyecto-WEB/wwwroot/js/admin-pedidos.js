(() => {
    'use strict';

    const config = document.getElementById('configAdminPedidos');

    if (!config) {
        return;
    }

    const elementoModal = document.getElementById('modalPedidoAdmin');
    const modal = new bootstrap.Modal(elementoModal);
    const textoModal = document.getElementById('textoModalPedido');
    const confirmar = document.getElementById('confirmarPedidoAdmin');
    const mensaje = document.getElementById('mensajeAdminPedidos');

    const token = config.querySelector(
        'input[name="__RequestVerificationToken"]'
    ).value;

    let seleccion = null;
    let procesando = false;

    function mostrarMensaje(texto, correcto) {
        mensaje.textContent = texto;
        mensaje.className = correcto
            ? 'alert alert-success'
            : 'alert alert-warning';
    }

    function crearBoton(texto, clase, datos) {
        const boton = document.createElement('button');

        boton.type = 'button';
        boton.className = clase;
        boton.textContent = texto;

        Object.entries(datos).forEach(([nombre, valor]) => {
            boton.dataset[nombre] = valor;
        });

        return boton;
    }

    function actualizarPedido(pedido) {
        const tarjeta = document.querySelector(
            `[data-tarjeta-pedido="${pedido.pedidoId}"]`
        );

        if (!tarjeta) {
            return;
        }

        tarjeta.querySelector('[data-estado]').textContent = pedido.estado;

        const acciones = tarjeta.querySelector('[data-acciones]');
        acciones.replaceChildren();

        if (pedido.estadoPedidoId >= 1 &&
            pedido.estadoPedidoId <= 3) {
            const siguientes = {
                1: 'En preparación',
                2: 'Listo para retiro',
                3: 'Entregado'
            };

            const siguiente = siguientes[pedido.estadoPedidoId];

            acciones.append(
                crearBoton(
                    siguiente,
                    'btn btn-success btn-sm',
                    {
                        operacion: 'avanzar',
                        id: pedido.pedidoId,
                        estado: pedido.estadoPedidoId,
                        siguiente
                    }
                ),
                document.createTextNode(' '),
                crearBoton(
                    'Cancelar',
                    'btn btn-outline-danger btn-sm',
                    {
                        operacion: 'cancelar',
                        id: pedido.pedidoId
                    }
                )
            );
        }

        const listado = document.getElementById('listadoPedidos');
        const filtro = listado?.dataset.filtroEstado;

        if (filtro && Number(filtro) !== pedido.estadoPedidoId) {
            tarjeta.remove();
        }

        const cantidad = document.getElementById('cantidadPedidos');

        if (cantidad && listado) {
            cantidad.textContent = listado.querySelectorAll(
                '[data-tarjeta-pedido]'
            ).length;
        }

        const pendientes = document.getElementById('pedidosPorAtender');
        const historial = document.getElementById('historialPedidos');

        if (pendientes && historial) {
            const destino = pedido.estadoPedidoId <= 3
                ? pendientes
                : historial;

            destino.appendChild(tarjeta);

            document.getElementById('cantidadPorAtender').textContent =
                pendientes.querySelectorAll(
                    '[data-tarjeta-pedido]'
                ).length;

            document.getElementById('cantidadHistorial').textContent =
                historial.querySelectorAll(
                    '[data-tarjeta-pedido]'
                ).length;
        }
    }

    async function consultarEstado(id) {
        const url = new URL(
            config.dataset.consultar,
            window.location.origin
        );

        url.searchParams.set('id', id);

        const respuesta = await fetch(url, {
            cache: 'no-store',
            headers: {
                Accept: 'application/json'
            }
        });

        if (!respuesta.ok) {
            return null;
        }

        const pedido = await respuesta.json();
        actualizarPedido(pedido);

        return pedido;
    }

    document.addEventListener('click', (evento) => {
        const boton = evento.target.closest(
            'button[data-operacion]'
        );

        if (!boton || procesando) {
            return;
        }

        seleccion = {
            id: Number(boton.dataset.id),
            estado: Number(boton.dataset.estado),
            operacion: boton.dataset.operacion
        };

        textoModal.textContent =
            seleccion.operacion === 'cancelar'
                ? `¿Desea cancelar el pedido #${seleccion.id}? ` +
                  'Las existencias se devolverán al inventario.'
                : `¿Desea cambiar el pedido #${seleccion.id} ` +
                  `a "${boton.dataset.siguiente}"?`;

        modal.show();
    });

    elementoModal.addEventListener('hide.bs.modal', (evento) => {
        if (procesando) {
            evento.preventDefault();
        }
    });

    confirmar.addEventListener('click', async () => {
        if (!seleccion || procesando) {
            return;
        }

        const operacion = { ...seleccion };

        procesando = true;
        confirmar.disabled = true;
        confirmar.textContent = 'Procesando...';

        const datos = new URLSearchParams();
        datos.set('__RequestVerificationToken', token);

        let url;

        if (operacion.operacion === 'cancelar') {
            url = config.dataset.cancelar;
            datos.set('id', operacion.id);
        } else {
            url = config.dataset.cambiar;
            datos.set('PedidoId', operacion.id);
            datos.set('EstadoActualId', operacion.estado);
        }

        try {
            const respuesta = await fetch(url, {
                method: 'POST',
                body: datos,
                headers: {
                    Accept: 'application/json'
                }
            });

            let resultado = null;

            if (respuesta.headers.get('content-type')
                ?.includes('application/json')) {
                resultado = await respuesta.json();
            }

            const actual = await consultarEstado(operacion.id);

            let texto = resultado?.mensaje ??
                'No se pudo completar la operación.';

            if (!respuesta.ok && actual) {
                texto += ` Estado actual: ${actual.estado}.`;
            }

            if (respuesta.ok && !actual) {
                texto += ' Actualice la consulta para ver el estado guardado.';
            }

            // Si el cambio se guardó pero el correo falló, se muestra como advertencia
            mostrarMensaje(
                texto,
                respuesta.ok && resultado?.correoEnviado !== false
            );
        } catch {
            mostrarMensaje(
                'No se pudo confirmar el resultado. ' +
                'Consulte el pedido antes de repetir la operación.',
                false
            );
        } finally {
            procesando = false;
            confirmar.disabled = false;
            confirmar.textContent = 'Confirmar';
            seleccion = null;
            modal.hide();
        }
    });
})();