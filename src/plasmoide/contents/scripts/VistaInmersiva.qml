// La portada llena la pantalla y sus orillas se funden con el fondo en movimiento.
import QtQuick
import QtQuick.Effects

Item {
    id: vista
    property string portada: ""
    property string animada: ""
    property bool mover: false      // hay música sonando y la ventana se ve
    clip: true

    property real fase: 0
    NumberAnimation on fase {
        from: 0; to: 1; duration: 22000; loops: Animation.Infinite
        running: vista.visible; paused: running && !vista.mover
    }

    Item {
        id: lienzo
        readonly property real lado: Math.min(vista.height, vista.width)      // la portada entera, sin recortar
        width: lado; height: lado
        anchors.horizontalCenter: parent.horizontalCenter
        y: (vista.height - lado) / 2
        layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
        layer.smooth: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: difuminado; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }
        Image {
            anchors.fill: parent
            visible: !movida.item
            source: vista.portada
            sourceSize: Qt.size(1400, 1400); asynchronous: true; smooth: true; mipmap: true
            fillMode: Image.PreserveAspectCrop
            scale: 0.994 + 0.006 * Math.cos(vista.fase * 2 * Math.PI)      // apenas respira
        }
        CaratulaMovida { id: movida; anchors.fill: parent; fuente: vista.animada; mover: vista.mover }
    }
    // máscara de orillas suaves: se pinta una sola vez por tamaño
    Canvas {
        id: difuminado
        width: lienzo.width; height: lienzo.height
        visible: false
        layer.enabled: true
        onWidthChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"), n = 36, borde = width * 0.12
            c.reset()
            for (var i = 0; i < n; i++) {
                var m = borde * i / n
                c.fillStyle = "rgba(0,0,0," + (1 / (n - i)) + ")"
                c.beginPath()
                c.roundedRect(m, m * 0.45, width - 2 * m, height - 1.45 * m, borde - m * 0.6, borde - m * 0.6)
                c.fill()
            }
        }
    }
}
