.pragma library
// Plasma guarda una entrada por cada orden DISTINTA que se ejecuta y no la borra nunca: con un número
// siempre nuevo, la lista crece sin fin y la barra se va poniendo lenta. Por eso cada sitio gira entre
// ocho variantes: basta para que la orden vuelva a ejecutarse y la lista deja de crecer.
var usados = {}
function s(sitio) {
    usados[sitio] = ((usados[sitio] || 0) + 1) % 8
    return usados[sitio]
}
