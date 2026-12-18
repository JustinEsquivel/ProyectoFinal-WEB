/**
 * CU-12 Gestionar pedidos: avanzar el estado o cancelar un pedido con un modal de confirmación y fetch,
 * sin recargar la página. Se usa en el panel, en la lista de pedidos y en el detalle.
 * Reglas de la entrega (también las valida el SP):
 *   - Después de la hora de cierre no se entregan pedidos.
 *   - Antes de la fecha de retiro se pide una justificación (mínimo 10 caracteres).
 */
(() => {
    'use strict';

    const config = document.getElementById('configAdminPedidos');

    if (!config) {
        return;
    }

    const MINIMO_JUSTIFICACION = 10;

    const estados = {
        1: { nombre: 'Pendiente', clase: 'estado-pendiente', icono: 'hourglass-split' },
        2: { nombre: 'En preparación', clase: 'estado-preparacion', icono: 'basket' },
        3: { nombre: 'Listo para retiro', clase: 'estado-listo', icono: 'bag-check' },
        4: { nombre: 'Entregado', clase: 'estado-entregado', icono: 'check2-circle' },
        5: { nombre: 'Cancelado', clase: 'estado-cancelado', icono: 'x-circle' }
    };

    const elementoModal = document.getElementById('modalPedidoAdmin');
    const modal = new bootstrap.Modal(elementoModal);
    const tituloModal = document.getElementById('tituloModalPedido');
    const textoModal = document.getElementById('textoModalPedido');
    const iconoModal = document.getElementById('iconoModalPedido');
    const confirmar = document.getElementById('confirmarPedidoAdmin');
    const volver = document.getElementById('volverPedidoAdmin');
    const mensaje = document.getElementById('mensajeAdminPedidos');

    const bloqueJustificacion = document.getElementById('bloqueJustificacion');
    const textoJustificacion = document.getElementById('textoJustificacion');
    const justificacion = document.getElementById('justificacionEntrega');
    const errorJustificacion = document.getElementById('errorJustificacion');
    const contadorJustificacion = document.getElementById('contadorJustificacion');

    const horaCierre = Number(config.dataset.horaCierre || 20);
    const horaCierreTexto = config.dataset.horaCierreTexto || `${horaCierre}:00`;
    const recargarTrasCambio = config.dataset.recargar === 'true';

    const token = config.querySelector(
        'input[name="__RequestVerificationToken"]'
    ).value;

    let seleccion = null;
    let procesando = false;

    /** Fecha local en formato yyyy-MM-dd (igual que data-retiro). */
    function hoyTexto() {
        const hoy = new Date();
        const dos = (n) => String(n).padStart(2, '0');
        return `${hoy.getFullYear()}-${dos(hoy.getMonth() + 1)}-${dos(hoy.getDate())}`;
    }

    function formatoFecha(texto) {
        const [anio, mes, dia] = texto.split('-');
        return `${dia}/${mes}/${anio}`;
    }

    function mostrarMensaje(texto, correcto) {
        mensaje.textContent = texto;
        mensaje.className = correcto
            ? 'alert alert-success'
            : 'alert alert-warning';
        mensaje.scrollIntoView({ behavior: 'smooth', block: 'center' });
    }

    // Mensaje que quedó pendiente antes de recargar el detalle
    const mensajeGuardado = sessionStorage.getItem('mensajeAdminPedidos');

    if (mensajeGuardado) {
        sessionStorage.removeItem('mensajeAdminPedidos');
        const { texto, correcto } = JSON.parse(mensajeGuardado);
        mostrarMensaje(texto, correcto);
    }

    function crearBoton(html, clase, datos) {
        const boton = document.createElement('button');

        boton.type = 'button';
        boton.className = clase;
        boton.innerHTML = html;

        Object.entries(datos).forEach(([nombre, valor]) => {
            boton.dataset[nombre] = valor;
        });

        return boton;
    }

    /** Pone el modal en modo confirmación, justificación o solo aviso. */
    function prepararModal({ titulo, texto, icono, tipoIcono, pedirJustificacion, soloAviso, textoBoton }) {
        tituloModal.textContent = titulo;
        textoModal.textContent = texto;
        iconoModal.className = 'aviso-icono mx-auto mb-3' + (tipoIcono ? ` aviso-icono-${tipoIcono}` : '');
        iconoModal.innerHTML = `<i class="bi bi-${icono}"></i>`;

        bloqueJustificacion.classList.toggle('d-none', !pedirJustificacion);
        justificacion.value = '';
        contadorJustificacion.textContent = '0';
        errorJustificacion.textContent = '';

        confirmar.classList.toggle('d-none', Boolean(soloAviso));
        confirmar.classList.toggle('btn-danger', tipoIcono === 'peligro');
        confirmar.classList.toggle('btn-primary', tipoIcono !== 'peligro');
        confirmar.textContent = textoBoton || 'Confirmar';
        volver.textContent = soloAviso ? 'Entendido' : 'Volver';
    }

    /** Actualiza la tarjeta con el estado guardado (color, ícono, progreso y botones). */
    function actualizarPedido(pedido) {
        const tarjeta = document.querySelector(
            `[data-tarjeta-pedido="${pedido.pedidoId}"]`
        );

        if (!tarjeta) {
            return;
        }

        const estado = estados[pedido.estadoPedidoId];
        const card = tarjeta.querySelector('[data-card-estado]');
        const chip = tarjeta.querySelector('[data-estado]');

        tarjeta.dataset.estadoId = pedido.estadoPedidoId;
        Object.values(estados).forEach((e) => {
            card.classList.remove(e.clase);
            chip.classList.remove(e.clase);
        });
        card.classList.add(estado.clase);
        chip.classList.add(estado.clase);
        chip.innerHTML = `<i class="bi bi-${estado.icono}"></i> <span data-estado-texto></span>`;
        chip.querySelector('[data-estado-texto]').textContent = pedido.estado;

        tarjeta.querySelector('.pedido-progreso')?.setAttribute('data-paso', pedido.estadoPedidoId);

        if (pedido.estadoPedidoId > 3) {
            tarjeta.querySelector('[data-aviso-retiro]')?.remove();
        }

        const acciones = tarjeta.querySelector('[data-acciones]');
        acciones.replaceChildren();

        if (pedido.estadoPedidoId >= 1 &&
            pedido.estadoPedidoId <= 3) {
            const siguiente = estados[pedido.estadoPedidoId + 1].nombre;

            acciones.append(
                crearBoton(
                    `<i class="bi bi-arrow-right-circle"></i> ${siguiente}`,
                    'btn btn-primary',
                    {
                        operacion: 'avanzar',
                        id: pedido.pedidoId,
                        estado: pedido.estadoPedidoId,
                        siguiente,
                        retiro: (pedido.fechaRetiro || '').substring(0, 10)
                    }
                ),
                crearBoton(
                    '<i class="bi bi-x-lg"></i> Cancelar',
                    'btn btn-outline-danger',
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

            destino.prepend(tarjeta);

            document.getElementById('cantidadPorAtender').textContent =
                pendientes.querySelectorAll('[data-tarjeta-pedido]').length;

            document.getElementById('cantidadHistorial').textContent =
                historial.querySelectorAll('[data-tarjeta-pedido]').length;

            document.getElementById('sinPedidosPorAtender')
                ?.classList.toggle('d-none', pendientes.querySelector('[data-tarjeta-pedido]') !== null);
        }

        // Indicadores del panel: cuántos pedidos hay en cada estado
        document.querySelectorAll('[data-kpi-estado]').forEach((kpi) => {
            kpi.textContent = document.querySelectorAll(
                `[data-tarjeta-pedido][data-estado-id="${kpi.dataset.kpiEstado}"]`
            ).length;
        });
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
            operacion: boton.dataset.operacion,
            justificar: false
        };

        if (seleccion.operacion === 'cancelar') {
            prepararModal({
                titulo: `¿Cancelar el pedido #${seleccion.id}?`,
                texto: 'Las existencias se devolverán al inventario y se le avisará al cliente.',
                icono: 'x-octagon',
                tipoIcono: 'peligro',
                textoBoton: 'Sí, cancelar pedido'
            });
        } else if (boton.dataset.siguiente === 'Entregado' && new Date().getHours() >= horaCierre) {
            // Después de la hora de cierre no se entrega (el SP también lo valida)
            seleccion = null;
            prepararModal({
                titulo: 'El supermercado ya cerró',
                texto: `La entrega de pedidos cierra a las ${horaCierreTexto}; ` +
                    `el pedido #${boton.dataset.id} se podrá marcar como entregado a partir de mañana.`,
                icono: 'moon-stars',
                tipoIcono: 'advertencia',
                soloAviso: true
            });
        } else if (boton.dataset.siguiente === 'Entregado' && boton.dataset.retiro > hoyTexto()) {
            // Entrega anticipada: se exige justificación
            seleccion.justificar = true;
            prepararModal({
                titulo: `Entregar el pedido #${seleccion.id} antes de tiempo`,
                texto: `Este pedido está programado para retirarse el ${formatoFecha(boton.dataset.retiro)}.`,
                icono: 'calendar-x',
                tipoIcono: 'advertencia',
                pedirJustificacion: true,
                textoBoton: 'Registrar entrega'
            });
            textoJustificacion.textContent =
                'Indique por qué se entrega antes de la fecha de retiro. Quedará registrado en el pedido.';
        } else {
            prepararModal({
                titulo: `¿Pasar el pedido #${seleccion.id} a "${boton.dataset.siguiente}"?`,
                texto: boton.dataset.siguiente === 'Listo para retiro'
                    ? 'Se le enviará un correo al cliente para avisarle que ya puede retirarlo.'
                    : 'El cliente verá el cambio de estado en «Mis pedidos».',
                icono: 'arrow-right-circle'
            });
        }

        modal.show();

        if (seleccion?.justificar) {
            elementoModal.addEventListener('shown.bs.modal', () => justificacion.focus(), { once: true });
        }
    });

    justificacion.addEventListener('input', () => {
        contadorJustificacion.textContent = justificacion.value.length;
        errorJustificacion.textContent = '';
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

        if (seleccion.justificar && justificacion.value.trim().length < MINIMO_JUSTIFICACION) {
            errorJustificacion.textContent = `Escriba al menos ${MINIMO_JUSTIFICACION} caracteres.`;
            justificacion.focus();
            return;
        }

        const operacion = { ...seleccion, justificacion: justificacion.value.trim() };
        const textoBoton = confirmar.textContent;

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

            if (operacion.justificar) {
                datos.set('Justificacion', operacion.justificacion);
            }
        }

        let recargar = false;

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
            const correcto = respuesta.ok && resultado?.correoEnviado !== false;
            recargar = respuesta.ok && recargarTrasCambio;

            if (recargar) {
                sessionStorage.setItem('mensajeAdminPedidos', JSON.stringify({ texto, correcto }));
            } else {
                mostrarMensaje(texto, correcto);
            }
        } catch {
            mostrarMensaje(
                'No se pudo confirmar el resultado. ' +
                'Consulte el pedido antes de repetir la operación.',
                false
            );
        } finally {
            procesando = false;
            confirmar.disabled = false;
            confirmar.textContent = textoBoton;
            seleccion = null;
            modal.hide();
        }

        if (recargar) {
            window.location.reload();
        }
    });
})();
