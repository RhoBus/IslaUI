// La misma batería de la barra: píldora con relleno según el porcentaje y el número recortado
import QtQuick

Item {
    id: bg
    property int pct: 100
    property bool charging: false
    property color tint: "white"
    readonly property color fillCol: charging ? Qt.rgba(0.30, 0.85, 0.39, 1) : (pct <= 20 ? Qt.rgba(1, 0.27, 0.23, 1) : tint)
    width: 29; height: 15

    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.mipmap: true
        layer.textureSize: Qt.size(width * 6, height * 6)
        Canvas {
            id: cv
            readonly property int ss: 6
            width: 29 * ss; height: 15 * ss
            scale: 1 / ss
            transformOrigin: Item.TopLeft
            property string key: [bg.pct, bg.charging, bg.fillCol, bg.tint].join()
            onKeyChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"), w = 29, h = 15, r = h / 2, n = Math.max(0, bg.pct)
                var f = n <= 0 ? 0 : 0.5 + (w - 0.5) * Math.min(100, n) / 100
                c.reset()
                c.scale(ss, ss)
                c.beginPath()
                c.moveTo(r, 0); c.arcTo(w, 0, w, h, r); c.arcTo(w, h, 0, h, r); c.arcTo(0, h, 0, 0, r); c.arcTo(0, 0, w, 0, r)
                c.closePath()
                c.clip()
                c.fillStyle = Qt.alpha(bg.tint, 0.45)
                c.fillRect(0, 0, w, h)
                if (f > 0.2) { c.clearRect(0, 0, f, h); c.fillStyle = bg.fillCol; c.fillRect(0, 0, f, h) }
                c.globalCompositeOperation = "destination-out"
                c.globalAlpha = 0.92
                c.fillStyle = "black"
                c.font = "bold 11px \"" + Qt.application.font.family + "\""
                c.textAlign = "center"
                c.textBaseline = "middle"
                c.fillText(n, w / 2 + (bg.charging ? 3 : 0), h / 2 + 0.5)
                if (bg.charging) {
                    var bx = n >= 100 ? 1.8 : 3.6
                    c.beginPath()
                    c.moveTo(bx + 3.6, 3.3); c.lineTo(bx, 8.2); c.lineTo(bx + 2.2, 8.2); c.lineTo(bx + 1.6, 11.7)
                    c.lineTo(bx + 5.2, 6.7); c.lineTo(bx + 3, 6.7); c.closePath()
                    c.fill()
                }
            }
        }
    }
}
