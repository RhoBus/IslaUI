// Chromium (Keep, OneNote) se pone su propio tamaño después de abrir y pisa la regla de KWin.
// Aquí se guarda el tamaño de cada app de Isla y se vuelve a aplicar cuando la ventana ya cargó.
import QtQuick
import QtCore
import org.kde.kwin

Item {
    id: raiz

    Settings {
        id: memoria
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/islaui/ventanas.conf"
        property string geometrias: "{}"
    }

    function clave(w) {
        if (!w || !w.normalWindow || w.transient) return ""
        var c = String(w.resourceClass || "")
        if (["org.islaui.notas", "org.islaui.musica", "tahoe-files", "terminal-isla", "io.github.cristal.settings"].indexOf(c) >= 0) return c
        var m = c.match(/^(?:chrome|chromium|brave|msedge|vivaldi)-(keep\.google\.com|www\.onenote\.com)__/)
        if (m) return m[1]
        return c === "plasmashell" && String(w.caption) === "Fotos de Isla" ? "fotos" : ""
    }
    function leer() { try { return JSON.parse(memoria.geometrias) || {} } catch (e) { return {} } }

    // maximizada, a pantalla completa o minimizada no es el tamaño que el usuario eligió
    function guardar(w, k) {
        if (w.fullScreen || w.minimized) return
        var g = w.frameGeometry, p = w.output ? w.output.geometry : null
        if (g.width < 200 || g.height < 150 || (p && g.width >= p.width - 2 && g.height >= p.height * 0.85)) return
        var todo = leer()
        todo[k] = { x: Math.round(g.x), y: Math.round(g.y), w: Math.round(g.width), h: Math.round(g.height) }
        memoria.geometrias = JSON.stringify(todo)
        memoria.sync()
    }

    // nunca fuera de la pantalla (por si se desconectó un monitor)
    function aplicar(w, g) {
        if (w.fullScreen || w.move || w.resize) return
        var p = null, pantallas = Workspace.screens, cx = g.x + g.w / 2, cy = g.y + 20
        for (var i = 0; i < pantallas.length; i++) {
            var r = pantallas[i].geometry
            if (cx >= r.x && cx < r.x + r.width && cy >= r.y && cy < r.y + r.height) p = r
        }
        var x = g.x, y = g.y, an = g.w, al = g.h
        if (!p) {
            p = w.output.geometry
            an = Math.min(an, p.width); al = Math.min(al, p.height)
            x = p.x + (p.width - an) / 2; y = p.y + (p.height - al) / 2
        }
        w.frameGeometry = Qt.rect(x, y, an, al)
    }

    Component {
        id: guardian
        QtObject {
            id: yo
            property var ventana
            property string clave
            property var meta: null        // lo que había guardado al abrir
            property int vuelta: 0
            property bool lista: false

            property Timer paso: Timer {
                interval: 120
                repeat: true
                running: true
                onTriggered: {
                    var w = yo.ventana
                    if (!w) { stop(); return }
                    // se insiste un momento: el navegador recoloca su ventana al terminar de cargar
                    if (yo.meta && !w.move && !w.resize) raiz.aplicar(w, yo.meta)
                    else yo.meta = null
                    interval = 250
                    if (++yo.vuelta >= 6) { stop(); yo.lista = true }
                }
            }
            property Connections cambios: Connections {
                target: yo.ventana
                function onInteractiveMoveResizeFinished() {
                    yo.meta = null; yo.lista = true
                    raiz.guardar(yo.ventana, yo.clave)
                }
                function onClosed() {
                    if (yo.lista) raiz.guardar(yo.ventana, yo.clave)
                    yo.paso.stop()
                    yo.destroy(1000)
                }
            }
        }
    }

    function vigilar(w) {
        var k = clave(w)
        if (k) guardian.createObject(raiz, { ventana: w, clave: k, meta: leer()[k] || null })
    }

    Connections {
        target: Workspace
        function onWindowAdded(w) { raiz.vigilar(w) }
    }
    // las que ya estaban abiertas al cargar el script solo se vigilan, no se mueven
    Component.onCompleted: {
        var ya = Workspace.windows
        for (var i = 0; i < ya.length; i++) {
            var k = clave(ya[i])
            if (k) guardian.createObject(raiz, { ventana: ya[i], clave: k, vuelta: 6 })
        }
    }
}
