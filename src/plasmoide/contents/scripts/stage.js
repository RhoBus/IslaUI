// IslaStage de IslaUI (se carga en KWin): deja en escena la app que usas, centrada,
// y guarda las demás de esa pantalla; la columna de la izquierda las muestra.
var PANTALLAS = [];     // las que tienen columna (lo escribe stage.sh)
function enColumna(salida) {
    if (!PANTALLAS.length || !salida || !salida.geometry) return true;
    return PANTALLAS.some(function (p) { return Math.abs(salida.geometry.x - p.x) < 2 && Math.abs(salida.geometry.y - p.y) < 2; });
}
function ventana(w) {
    return w && w.normalWindow && !w.skipTaskbar && !w.deleted;
}
function aqui(w) {
    return w.onAllDesktops || w.desktops.length === 0 || w.desktops.indexOf(workspace.currentDesktop) >= 0;
}
function centrar(w) {
    if (w.fullScreen || !w.moveable || w.move || w.resize) return;
    var a = workspace.clientArea(KWin.PlacementArea, w);
    var g = w.frameGeometry;
    // una ventana maximizada ya ocupa el escenario (la columna tiene su sitio reservado)
    if (g.width >= a.width - 2 && g.height >= a.height - 2) return;
    // en la pantalla de la columna se centra sin meterse debajo de ella
    var o = w.output && w.output.geometry;
    if (o && PANTALLAS.length && enColumna(w.output) && a.x < o.x + 176)
        a = { x: o.x + 176, y: a.y, width: a.width - (o.x + 176 - a.x), height: a.height };
    var ancho = w.resizeable ? Math.min(g.width, a.width) : g.width;
    var alto = w.resizeable ? Math.min(g.height, a.height) : g.height;
    w.frameGeometry = {
        x: Math.round(a.x + Math.max(0, (a.width - ancho) / 2)),
        y: Math.round(a.y + Math.max(0, (a.height - alto) / 2)),
        width: ancho, height: alto
    };
}
function escena(activa) {
    if (!ventana(activa)) return;              // escritorio, barra, Faro: no cambian la escena
    if (!enColumna(activa.output)) return;
    var lista = workspace.windowList();
    for (var i = 0; i < lista.length; i++) {
        var w = lista[i];
        if (w === activa || !ventana(w) || !aqui(w) || w.minimized || !w.minimizable) continue;
        if (w.output !== activa.output) continue;   // cada pantalla tiene su escena
        if (w.resourceClass.toString() === activa.resourceClass.toString()) continue;   // misma app: juntas
        w.minimized = true;
    }
    if (!activa.transient) centrar(activa);
}
workspace.windowActivated.connect(escena);
escena(workspace.activeWindow);
