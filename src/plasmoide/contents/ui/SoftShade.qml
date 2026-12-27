// Degradado detrás del centro de control para que se lea, sin que se note dónde empieza ni dónde acaba:
// todas las transiciones son largas y arrancan y terminan con pendiente cero
import QtQuick

Canvas {
    id: s
    property color tone: "black"
    property real strength: 0.18
    property real riseX: 340     // ancho de la entrada desde la izquierda
    property real riseY: 230     // alto de la entrada desde la barra
    property real fallY: 420     // alto de la salida hacia abajo
    onToneChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"), w = width, h = height
        c.reset()
        if (w < 2 || h < 2) return
        function smooth(t) { return t * t * t * (t * (t * 6 - 15) + 10) }
        // añade una rampa suave entre las posiciones a y b (0..1) de un degradado
        function ramp(g, a, b, v0, v1, col, k) {
            for (var i = 0; i <= 16; i++) {
                var t = i / 16
                g.addColorStop(a + (b - a) * t, Qt.rgba(col.r, col.g, col.b, k * (v0 + (v1 - v0) * smooth(t))))
            }
        }
        var gx = c.createLinearGradient(0, 0, w, 0)
        ramp(gx, 0, Math.min(1, riseX / w), 0, 1, tone, strength)
        c.fillStyle = gx
        c.fillRect(0, 0, w, h)
        var top = Math.min(0.45, riseY / h), bottom = Math.max(top + 0.01, 1 - fallY / h)
        var gy = c.createLinearGradient(0, 0, 0, h), black = Qt.rgba(0, 0, 0, 1)
        ramp(gy, 0, top, 0, 1, black, 1)
        ramp(gy, bottom, 1, 1, 0, black, 1)
        c.globalCompositeOperation = "destination-in"
        c.fillStyle = gy
        c.fillRect(0, 0, w, h)
        c.globalCompositeOperation = "source-over"
    }
}
