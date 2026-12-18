(() => {
    'use strict';

    const config = document.getElementById('configAdminUsuarios');

    if (!config) {
        return;
    }

    const elementoModal = document.getElementById('modalUsuarioAdmin');
    const modal = new bootstrap.Modal(elementoModal);
    const textoModal = document.getElementById('textoModalUsuario');
    const confirmar = document.getElementById('confirmarUsuarioAdmin');
    const mensaje = document.getElementById('mensajeAdminUsuarios');
    const buscar = document.getElementById('buscarUsuario');
    const cantidad = document.getElementById('cantidadUsuarios');
    const sinResultados = document.getElementById('sinResultadosUsuarios');
    const filas = Array.from(document.querySelectorAll('[data-fila-usuario]'));

    const token = config.querySelector(
        'input[name="__RequestVerificationToken"]'
    ).value;

    let seleccion = null;
    let procesando = false;

    // Sin tildes ni mayúsculas, para que "maria" encuentre "María"
    function normalizar(texto) {
        return texto.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().trim();
    }

    // Búsqueda en vivo: filtra las filas mientras se escribe
    function filtrar() {
        const texto = normalizar(buscar.value);
        let visibles = 0;

        filas.forEach((fila) => {
            const coincide = normalizar(fila.dataset.busqueda).includes(texto);
            fila.classList.toggle('d-none', !coincide);

            if (coincide) {
                visibles++;
            }
        });

        cantidad.textContent = visibles;
        sinResultados.classList.toggle('d-none', visibles > 0);
    }

    function mostrarMensaje(texto, correcto) {
        mensaje.textContent = texto;
        mensaje.className = correcto ? 'alert alert-success' : 'alert alert-warning';
    }

    // Refleja el cambio en la fila sin recargar la página
    function actualizarFila(operacion) {
        const fila = document.querySelector(`[data-fila-usuario="${operacion.id}"]`);
        const boton = fila.querySelector(`button[data-operacion="${operacion.tipo}"]`);

        if (operacion.tipo === 'rol') {
            const esAdministrador = operacion.rolId === 1;

            const rol = fila.querySelector('[data-rol]');
            rol.textContent = esAdministrador ? 'Administrador' : 'Cliente';
            rol.className = 'chip-st ' + (esAdministrador ? 'chip-rol-admin' : 'chip-rol-cliente');
            boton.textContent = esAdministrador ? 'Hacer cliente' : 'Hacer administrador';
            boton.dataset.rolId = esAdministrador ? 2 : 1;
        } else {
            const estado = fila.querySelector('[data-estado]');

            estado.textContent = operacion.activo ? 'Activo' : 'Inactivo';
            estado.className = 'chip-st ' + (operacion.activo ? 'chip-activo' : 'chip-inactivo');
            boton.textContent = operacion.activo ? 'Desactivar' : 'Activar';
            boton.className = 'btn btn-sm btn-pill ' + (operacion.activo ? 'btn-outline-danger' : 'btn-outline-success');
            boton.dataset.activo = operacion.activo ? 'false' : 'true';
        }
    }

    buscar.addEventListener('input', filtrar);

    document.addEventListener('click', (evento) => {
        const boton = evento.target.closest('button[data-operacion]');

        if (!boton || procesando) {
            return;
        }

        seleccion = {
            tipo: boton.dataset.operacion,
            id: Number(boton.dataset.id),
            rolId: Number(boton.dataset.rolId),
            activo: boton.dataset.activo === 'true'
        };

        const nombre = boton.dataset.nombre;

        if (seleccion.tipo === 'rol') {
            textoModal.textContent = `¿Desea cambiar el rol de ${nombre} a "${seleccion.rolId === 1 ? 'Administrador' : 'Cliente'}"?`;
        } else {
            textoModal.textContent = seleccion.activo
                ? `¿Desea activar a ${nombre}? Podrá volver a iniciar sesión.`
                : `¿Desea desactivar a ${nombre}? Si tiene una sesión abierta se cerrará de inmediato y no podrá volver a iniciar sesión.`;
        }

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
        datos.set('UsuarioId', operacion.id);

        let url;

        if (operacion.tipo === 'rol') {
            url = config.dataset.cambiarRol;
            datos.set('RolId', operacion.rolId);
        } else {
            url = config.dataset.cambiarEstado;
            datos.set('Activo', operacion.activo);
        }

        try {
            const respuesta = await fetch(url, {
                method: 'POST',
                body: datos,
                headers: { Accept: 'application/json' }
            });

            let resultado = null;

            if (respuesta.headers.get('content-type')?.includes('application/json')) {
                resultado = await respuesta.json();
            }

            // Si la sesión expiró, fetch sigue la redirección al login y no llega JSON
            if (respuesta.redirected || !resultado) {
                window.location.reload();
                return;
            }

            if (respuesta.ok) {
                actualizarFila(operacion);
            }

            mostrarMensaje(resultado.mensaje, respuesta.ok);
        } catch {
            mostrarMensaje('No se pudo completar la operación. Actualice la página e intente de nuevo.', false);
        } finally {
            procesando = false;
            confirmar.disabled = false;
            confirmar.textContent = 'Confirmar';
            seleccion = null;
            modal.hide();
        }
    });
})();
