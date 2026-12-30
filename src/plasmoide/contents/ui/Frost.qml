// Recorre "target", localiza las piezas marcadas con isGlass y pide el desenfoque justo detrás de ellas.
// Si el complemento no está instalado, no hace nada (ok = false).
import QtQuick
import QtQuick.Window
import QtCore
import "modo.js" as Modo

Item {
    id: frost
    property Item target
    property bool running: false
    property int interval: 33
    property bool apagado: false
    readonly property bool ok: impl.status === Loader.Ready && !apagado
    // modo.js no avisa de sus cambios: se mira cada poco; al apagar se retira el desenfoque pedido
    Timer {
        interval: 1500; repeat: true; running: true; triggeredOnStart: true
        onTriggered: {
            if (frost.apagado === Modo.sinBlur) return
            if (Modo.sinBlur && impl.status === Loader.Ready && frost.target) impl.item.apply(frost.target, [])
            frost.last = ""
            frost.apagado = Modo.sinBlur
        }
    }
    property string last: ""
    property int ticks: 0

    Loader {
        id: impl
        source: StandardPaths.writableLocation(StandardPaths.GenericDataLocation) + "/dynamic-island/blur/BlurImpl.qml"
    }
    property int burst: 0            // tras un cambio se insiste en cada fotograma
    property var nudger: null
    Timer {
        // en modo ligero, en reposo se revisa tres veces menos (al animar sigue igual)
        interval: Modo.ligero && frost.interval >= 80 ? frost.interval * 3 : frost.interval
        repeat: true
        running: frost.running && frost.ok && frost.target !== null
        // si la ventana no ha dibujado nada nuevo, nada se ha movido: no hace falta recorrerla
        onTriggered: if (frost.sucio || frost.burst > 0 || !frost.target.Window.window) frost.update()
        onRunningChanged: { frost.last = ""; frost.burst = 0; frost.sucio = true }
    }
    // repaso lento por si Plasma o KWin retiraron el desenfoque sin que la ventana se redibujara
    Timer {
        interval: 1500; repeat: true
        running: frost.running && frost.ok && frost.target !== null
        onTriggered: { frost.ticks = 30; frost.update() }
    }
    property bool sucio: true        // hubo un fotograma desde el último repaso
    // KWin solo recoge la región nueva cuando la ventana dibuja otro fotograma: se fuerza uno
    function nudge() {
        if (!nudger)
            nudger = Qt.createQmlObject('import QtQuick; Rectangle { width: 1; height: 1; color: "#01000000" }', target)
        nudger.color = nudger.color.a > 0.006 ? "#01000000" : "#02000000"
    }
    function collect(it, alpha, clip, out) {
        if (!it.visible) return
        var a = alpha * it.opacity
        if (a < 0.35) return
        // la posición solo se calcula para las piezas de cristal y las que recortan
        var glass = it.isGlass === true, clips = it.clip
        var r = glass || clips ? it.mapToItem(null, 0, 0, it.width, it.height) : null
        if (glass && r.width > 1 && r.height > 1 && it.width > 0)
            out.push([r.x, r.y, r.width, r.height, Math.min(it.radius * r.width / it.width, r.width / 2, r.height / 2),
                      clip.x, clip.y, clip.width, clip.height].map(Math.round))
        if (clips) {
            var x1 = Math.max(clip.x, r.x), y1 = Math.max(clip.y, r.y)
            clip = Qt.rect(x1, y1, Math.max(0, Math.min(clip.x + clip.width, r.x + r.width) - x1),
                           Math.max(0, Math.min(clip.y + clip.height, r.y + r.height) - y1))
        }
        var ch = it.children
        for (var i = 0; i < ch.length; i++) collect(ch[i], a, clip, out)
    }
    // Con "eager" se repite justo antes de cada fotograma: si la ventana acaba de cambiar de tamaño
    // (Plasma borra ahí el desenfoque), se vuelve a pedir dentro del mismo fotograma
    property bool eager: false
    Connections {
        target: (frost.running && frost.ok && frost.target) ? frost.target.Window.window : null
        function onAfterAnimating() { if (frost.eager) frost.update(); else frost.sucio = true }
    }
    function update() {
        sucio = false
        var out = []
        collect(target, 1, Qt.rect(-10000, -10000, 20000, 20000), out)
        // Plasma borra el desenfoque al cambiar el tamaño de la ventana (p. ej. al pasar de un menú a otro),
        // así que el tamaño de la ventana también cuenta como cambio
        var w = target.Window.window
        var s = JSON.stringify(out) + (w ? [w.x, w.y, w.width, w.height, w.visible].join() : "")
        if (s !== last) { last = s; ticks = 0; burst = 30 }
        else if (burst > 0) --burst
        else if (++ticks < 30) return
        else ticks = 0
        impl.item.apply(target, out)
        nudge()
    }
}
