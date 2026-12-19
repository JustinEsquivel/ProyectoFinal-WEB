// Encabezado fijo: se compacta al bajar y vuelve a su tamaño arriba.
// También actualiza --st-alto-header para que los enlaces con ancla
// (#catalogo) no queden tapados por el encabezado.
(function () {
    const header = document.querySelector('.st-header');
    if (!header) return;

    // Dos umbrales distintos para que no parpadee: al compactarse el
    // encabezado se encoge y el scroll cambia unos píxeles.
    const BAJAR = 80;
    const SUBIR = 10;

    function revisarScroll() {
        const y = window.scrollY;
        if (y > BAJAR) header.classList.add('compacto');
        else if (y < SUBIR) header.classList.remove('compacto');
    }

    function actualizarAlto() {
        document.documentElement.style.setProperty('--st-alto-header', header.offsetHeight + 'px');
    }

    window.addEventListener('scroll', revisarScroll, { passive: true });
    if ('ResizeObserver' in window) new ResizeObserver(actualizarAlto).observe(header);
    window.addEventListener('resize', actualizarAlto);

    revisarScroll();
    actualizarAlto();
})();
