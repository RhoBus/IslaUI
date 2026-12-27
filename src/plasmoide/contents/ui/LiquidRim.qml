// Borde de vidrio: un filo fino, con la luz arriba a la izquierda y abajo a la derecha
import QtQuick

Canvas {
    id: rim
    property real radius: 24
    property real k: 1       // intensidad del filo
    anchors.fill: parent
    antialiasing: true
    onRadiusChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        var c = getContext("2d")
        c.reset()
        var w = width, h = height
        if (w < 8 || h < 8) return
        function stroke(inset, lw, a1, a2) {
            var r = Math.max(1, Math.min(radius - inset, (w - 2 * inset) / 2, (h - 2 * inset) / 2))
            var g = c.createLinearGradient(0, 0, Math.min(w, h * 2), h)
            g.addColorStop(0.0, "rgba(255,255,255," + a1 + ")")
            g.addColorStop(0.35, "rgba(255,255,255," + a1 * 0.12 + ")")
            g.addColorStop(0.65, "rgba(255,255,255," + a2 * 0.10 + ")")
            g.addColorStop(1.0, "rgba(255,255,255," + a2 + ")")
            c.strokeStyle = g
            c.lineWidth = lw
            c.beginPath()
            c.roundedRect(inset, inset, w - 2 * inset, h - 2 * inset, r, r)
            c.stroke()
        }
        stroke(0.6, 1.0, Math.min(1, 0.55 * k), Math.min(1, 0.35 * k))   // un solo filo fino
    }
}
