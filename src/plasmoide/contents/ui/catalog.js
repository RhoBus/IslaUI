.pragma library
// Cada widget y sus variantes: [nombre, ancho, alto]
var kinds = [["clock", "Reloj"], ["calendar", "Calendario"], ["weather", "Clima"], ["battery", "Batería"],
             ["music", "Música"], ["system", "Sistema"], ["photo", "Fotos"], ["progress", "Progreso"]]
var variants = {
    "clock": [["Digital", 328, 120], ["Analógico", 157, 157], ["Vertical", 157, 157]],
    "calendar": [["Mes", 240, 232], ["Hoy", 157, 157]],
    "weather": [["Clásico", 157, 157], ["Panorámico", 328, 157], ["Mínimo", 157, 72]],
    "battery": [["Anillo", 157, 157], ["Barra", 328, 92]],
    "music": [["Mediana", 328, 157], ["Grande", 328, 340], ["Pequeña", 157, 157]],
    "system": [["Anillos", 328, 157], ["Memoria", 157, 157]],
    "photo": [["Cuadrada", 200, 200], ["Panorámica", 328, 180]],
    "progress": [["Año", 328, 110], ["Hoy", 157, 157]]
}
function size(kind, v) { var l = variants[kind] || variants.clock; var x = l[v] || l[0]; return [x[1], x[2]] }
function name(kind, v) { var l = variants[kind] || variants.clock; return (l[v] || l[0])[0] }

// Imán al mover: bordes y centros con los demás widgets, separación fija entre vecinos y márgenes de la pantalla.
// others: [{x, y, w, h}]. Devuelve la posición ajustada y dónde dibujar cada guía (-1 = ninguna)
var GAP = 14, NEAR = 14
function nearest(value, options) {
    var best = null
    options.forEach(function (o) {
        var d = Math.abs(o[0] - value)
        if (d <= NEAR && (best === null || d < best[0])) best = [d, o[0], o[1]]
    })
    return best === null ? [value, -1] : [Math.round(best[1]), Math.round(best[2])]
}
function snap(others, x, y, w, h, screenW) {
    var xs = [[24, 24], [screenW - 24 - w, screenW - 24], [(screenW - w) / 2, screenW / 2]], ys = [[50, 50]]
    others.forEach(function (o) {
        xs.push([o.x, o.x], [o.x + o.w - w, o.x + o.w], [o.x + (o.w - w) / 2, o.x + o.w / 2],
                [o.x + o.w + GAP, o.x + o.w + GAP], [o.x - GAP - w, o.x - GAP])
        ys.push([o.y, o.y], [o.y + o.h - h, o.y + o.h], [o.y + (o.h - h) / 2, o.y + o.h / 2],
                [o.y + o.h + GAP, o.y + o.h + GAP], [o.y - GAP - h, o.y - GAP])
    })
    var a = nearest(x, xs), b = nearest(y, ys)
    return { x: a[0], y: b[0], gx: a[1], gy: b[1] }
}
// Imán al cambiar de tamaño: se ajusta a su tamaño normal o al borde o medida de otro widget
function snapScale(others, x, y, bw, bh, k) {
    var options = [[1, NEAR / bw]]
    others.forEach(function (o) {
        [(o.x + o.w - x) / bw, o.w / bw].forEach(function (v) { options.push([v, NEAR / bw]) });
        [(o.y + o.h - y) / bh, o.h / bh].forEach(function (v) { options.push([v, NEAR / bh]) })
    })
    var best = k, dist = Infinity
    options.forEach(function (o) {
        var d = Math.abs(o[0] - k)
        if (o[0] >= 0.6 && o[0] <= 2 && d <= o[1] && d < dist) { best = o[0]; dist = d }
    })
    return best
}
