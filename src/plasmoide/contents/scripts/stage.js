// IslaStage de IslaUI (se carga en KWin): deja en escena la app que usas, centrada,
// y guarda las demás de esa pantalla; la columna de la izquierda las muestra.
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
