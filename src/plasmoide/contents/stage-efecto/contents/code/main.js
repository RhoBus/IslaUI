// Animaciones de IslaStage: las ventanas vuelan a la columna de la izquierda, vuelven de ella
// y se deslizan al centrarse.
var DURACION = animationTime(420);
// pantallas con columna; stage.sh pone aquí sus medidas
var PANTALLAS = [];

// a dónde vuela la ventana: miniatura en la columna de su pantalla, a la altura media
function destino(w) {
    var g = w.geometry, p = null;
    var ancho = 144, alto = Math.max(60, Math.min(108, ancho * g.height / Math.max(1, g.width)));
    var cx = g.x + g.width / 2, cy = g.y + g.height / 2;
    for (var i = 0; i < PANTALLAS.length; i++) {
        var r = PANTALLAS[i];
        if (cx >= r.x && cx < r.x + r.width && cy >= r.y && cy < r.y + r.height) p = r;
    }
    // en un monitor sin columna se encoge hacia abajo, en su sitio
    if (!p && PANTALLAS.length) return { ancho: ancho, alto: alto, dx: 0, dy: g.height / 2 };
    p = p || effects.virtualScreenGeometry;
    return {
        ancho: ancho, alto: alto,
        dx: (p.x + 90) - (g.x + g.width / 2),
        dy: (p.y + p.height / 2) - (g.y + g.height / 2)
    };
}
function volar(w, guardar) {
    if (effects.hasActiveFullScreenEffect || !w.normalWindow) return;
    if (w.islaVuelo) { cancel(w.islaVuelo); w.islaVuelo = null; }
    var d = destino(w), g = w.geometry;
    var chico = { value1: d.ancho, value2: d.alto }, grande = { value1: g.width, value2: g.height };
    var lejos = { value1: d.dx, value2: d.dy }, aqui = { value1: 0, value2: 0 };
    w.islaVuelo = animate({
        window: w, duration: DURACION, curve: guardar ? QEasingCurve.InOutCubic : QEasingCurve.OutCubic,
        animations: [
            { type: Effect.Size, from: guardar ? grande : chico, to: guardar ? chico : grande },
            { type: Effect.Translation, from: guardar ? aqui : lejos, to: guardar ? lejos : aqui },
            { type: Effect.Opacity, from: guardar ? 1.0 : 0.25, to: guardar ? 0.15 : 1.0 }
        ]
    });
}
function deslizar(w, antes) {
    if (!w.normalWindow || w.minimized || w.move || w.resize || effects.hasActiveFullScreenEffect) return;
    var g = w.geometry;
    // solo cuando se recoloca sin cambiar de tamaño (al pasar al centro)
    if (Math.abs(g.width - antes.width) > 2 || Math.abs(g.height - antes.height) > 2) return;
    var dx = antes.x - g.x, dy = antes.y - g.y;
    if (Math.abs(dx) + Math.abs(dy) < 8) return;
    animate({
        window: w, duration: DURACION, curve: QEasingCurve.OutCubic,
        animations: [{ type: Effect.Translation, from: { value1: dx, value2: dy }, to: { value1: 0, value2: 0 } }]
    });
}
function vigilar(w) {
    // cada señal por separado: si una fallara, las demás siguen funcionando
    try { w.minimizedChanged.connect(function () { volar(w, w.minimized); }); } catch (e) { print("IslaUI Stage: " + e); }
    try { w.windowFrameGeometryChanged.connect(deslizar); } catch (e) { print("IslaUI Stage: " + e); }
}
effects.windowAdded.connect(vigilar);
effects.stackingOrder.forEach(vigilar);
print("IslaUI Stage: animaciones listas, ventanas vigiladas: " + effects.stackingOrder.length);
