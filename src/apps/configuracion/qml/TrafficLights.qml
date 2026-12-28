import QtQuick
import QtQuick.Window
import Cristal

// Botones de ventana compactos: cerrar, minimizar y maximizar.
// Círculos de 13 px; el símbolo aparece al pasar el ratón por el grupo.
Row {
    id: tl
    spacing: 8
    readonly property var w: Window.window
    readonly property bool maxed: w && (w.visibility === Window.Maximized || w.visibility === Window.FullScreen)
    readonly property bool active: w ? w.active : true
    property bool hot: hover.hovered

    HoverHandler { id: hover }

    readonly property var lista: [
        { c: "#ff5f57", e: "#e0443e", k: "close" },
        { c: "#febc2e", e: "#dea123", k: "min" },
        { c: "#28c840", e: "#1aab29", k: "max" }
    ]
    Repeater {
        // a la derecha, cerrar queda en la esquina
        model: Theme.derecha ? [tl.lista[1], tl.lista[2], tl.lista[0]] : tl.lista
        delegate: Rectangle {
            id: dot
            width: 13; height: 13; radius: 6.5
            color: tl.active || tl.hot ? modelData.c : (Theme.dark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.16))
            border.width: 0.5
            border.color: tl.active || tl.hot ? modelData.e : "transparent"
            opacity: ma.pressed ? 0.7 : 1

            Canvas {
                anchors.fill: parent
                visible: tl.hot
                property string kind: modelData.k
                property bool maxed: tl.maxed
                onMaxedChanged: requestPaint()
                onPaint: {
                    var g = getContext("2d")
                    g.reset()
                    g.strokeStyle = "rgba(0,0,0,0.55)"
                    g.fillStyle = "rgba(0,0,0,0.55)"
                    g.lineWidth = 1.2
                    g.lineCap = "round"
                    var m = width / 2
                    if (kind === "close") {
                        g.beginPath(); g.moveTo(m - 2.6, m - 2.6); g.lineTo(m + 2.6, m + 2.6)
                        g.moveTo(m + 2.6, m - 2.6); g.lineTo(m - 2.6, m + 2.6); g.stroke()
                    } else if (kind === "min") {
                        g.beginPath(); g.moveTo(m - 3, m); g.lineTo(m + 3, m); g.stroke()
                    } else {
                        // dos triángulos opuestos: ampliar / restaurar
                        g.beginPath(); g.moveTo(m - 3.2, m + 0.2); g.lineTo(m - 3.2, m - 3.2); g.lineTo(m + 0.2, m - 3.2); g.closePath(); g.fill()
                        g.beginPath(); g.moveTo(m + 3.2, m - 0.2); g.lineTo(m + 3.2, m + 3.2); g.lineTo(m - 0.2, m + 3.2); g.closePath(); g.fill()
                    }
                }
            }
            MouseArea {
                id: ma
                anchors.fill: parent
                anchors.margins: -3
                onClicked: {
                    if (!tl.w) return
                    if (modelData.k === "close") tl.w.dismiss ? tl.w.dismiss() : tl.w.close()
                    else if (modelData.k === "min") tl.w.showMinimized()
                    else tl.maxed ? tl.w.showNormal() : tl.w.showMaximized()
                }
            }
        }
    }
}
