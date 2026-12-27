import QtQuick
import QtQuick.Controls.Basic
import Cristal

// Flecha fina de atrás/adelante dibujada a mano (no depende del tema de iconos).
AbstractButton {
    id: b
    property bool forward: false
    implicitWidth: 28
    implicitHeight: 26
    hoverEnabled: true
    background: Rectangle {
        radius: height / 2
        color: b.hovered && b.enabled ? Theme.ctlHover : "transparent"
    }
    contentItem: Canvas {
        opacity: b.enabled ? 0.85 : 0.3
        property color ink: Theme.text
        onInkChanged: requestPaint()
        onPaint: {
            var g = getContext("2d")
            g.reset()
            g.strokeStyle = ink
            g.lineWidth = 1.6
            g.lineCap = "round"
            g.lineJoin = "round"
            var cx = width / 2, cy = height / 2, d = b.forward ? 1 : -1
            g.beginPath()
            g.moveTo(cx - 2 * d, cy - 5)
            g.lineTo(cx + 2.5 * d, cy)
            g.lineTo(cx - 2 * d, cy + 5)
            g.stroke()
        }
    }
}
