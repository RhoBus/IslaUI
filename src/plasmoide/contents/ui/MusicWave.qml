import QtQuick

// Onda de música de la píldora: cápsulas con degradado tomado de la carátula,
// calculadas en cada fotograma (sin redondear a píxeles) para que fluyan sin saltos
Item {
    id: mw
    property bool playing: false
    property bool active: true          // se está viendo
    property color ink: "white"         // color de la barra: decide si la onda va clara u oscura
    property url art: ""
    width: 30
    height: 20

    property real amp: playing ? 1 : 0  // al pausar se recoge en puntos
    Behavior on amp { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.32, 0.72, 0, 1, 1, 1] } }
    property real t: 0
    FrameAnimation {
        running: mw.active && (mw.playing || mw.amp > 0.001)
        onTriggered: mw.t += Math.min(frameTime, 0.05)
    }

    // ---- color de la carátula ----
    property color base: "#7fd4ff"
    property bool found: false
    readonly property bool light: ink.hslLightness > 0.5
    readonly property real hue: found ? Math.max(0, base.hslHue) : 0.55
    readonly property real sat: found ? (base.hslSaturation < 0.12 ? 0 : Math.max(0.65, base.hslSaturation)) : 0.85
    property color c1: Qt.hsla(hue, sat, light ? 0.78 : 0.44, 1)
    property color c2: Qt.hsla((hue + 0.12) % 1, sat, light ? 0.62 : 0.32, 1)
    Behavior on c1 { ColorAnimation { duration: 600 } }
    Behavior on c2 { ColorAnimation { duration: 600 } }

    property string loaded: ""
    function load() {
        var u = String(art)
        found = false
        if (loaded !== "" && loaded !== u) cv.unloadImage(loaded)
        loaded = u
        if (u === "") return
        if (cv.isImageLoaded(u)) cv.requestPaint(); else cv.loadImage(u)
    }
    onArtChanged: load()
    Component.onCompleted: load()
    Canvas {
        id: cv
        width: 12; height: 12
        opacity: 0.01; z: -10
        onImageLoaded: requestPaint()
        onAvailableChanged: if (available) mw.load()
        onPaint: {
            if (mw.loaded === "" || !isImageLoaded(mw.loaded)) return
            var g = getContext("2d")
            g.clearRect(0, 0, width, height)
            g.drawImage(mw.loaded, 0, 0, width, height)
            var d = g.getImageData(0, 0, width, height).data
            var r = 0, gg = 0, b = 0, sum = 0
            for (var i = 0; i < d.length; i += 4) {
                var hi = Math.max(d[i], d[i + 1], d[i + 2]), lo = Math.min(d[i], d[i + 1], d[i + 2])
                var k = Math.pow((hi - lo) / 255, 2) + 0.004      // pesan más los colores vivos
                r += d[i] * k; gg += d[i + 1] * k; b += d[i + 2] * k; sum += k
            }
            if (sum > 0) { mw.base = Qt.rgba(r / sum / 255, gg / sum / 255, b / sum / 255, 1); mw.found = true }
        }
    }

    function mix(a, b, k) { return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1) }
    // suma de ondas con ritmos que no coinciden: nunca se repite igual
    function level(i) {
        var v = 0.50 * Math.sin(t * 9.5 - i * 0.95)
              + 0.30 * Math.sin(t * 15.1 + i * 1.70)
              + 0.20 * Math.sin(t * 6.2 - i * 2.40)
        var beat = 0.82 + 0.18 * Math.sin(t * 4.1)
        var bell = 1 - Math.abs(i - 2.5) * 0.12          // un poco más alta en el centro
        return Math.max(0, Math.min(1, (0.52 + 0.55 * v) * beat * bell))
    }

    Repeater {
        model: 6
        Rectangle {
            required property int index
            readonly property color tone: mw.mix(mw.c1, mw.c2, index / 5)
            antialiasing: true
            x: index * 5.4
            width: 3; radius: 1.5
            height: 3 + mw.amp * (mw.height - 3) * mw.level(index)
            y: (mw.height - height) / 2
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(tone, 1.18) }
                GradientStop { position: 1; color: tone }
            }
        }
    }
}
