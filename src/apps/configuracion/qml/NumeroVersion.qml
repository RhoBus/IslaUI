import QtQuick

// El número de versión en degradado: cada cifra entra con rebote y los colores fluyen.
// Se pinta con Canvas para no depender de módulos que no traen las versiones viejas de Qt.
Item {
    id: n
    property string texto: ""
    property int tam: 230
    property real fase: 0
    implicitWidth: fila.width; implicitHeight: tam * 1.1
    NumberAnimation on fase { from: 0; to: 1; duration: 6000; loops: Animation.Infinite; running: n.visible }
    Timer { interval: 40; repeat: true; running: n.visible; onTriggered: { for (var i = 0; i < cifras.count; i++) { var c = cifras.itemAt(i); if (c) c.pintar() } } }
    FontMetrics { id: medida; font.family: "sans-serif"; font.pixelSize: n.tam; font.weight: Font.ExtraBold }

    Row {
        id: fila
        anchors.centerIn: parent
        spacing: -n.tam * 0.025
        Repeater {
            id: cifras
            model: n.texto.length
            delegate: Item {
                id: cifra
                required property int index
                readonly property string letra: n.texto.charAt(index)
                width: medida.advanceWidth(letra) + 8; height: n.tam * 1.1
                function pintar() { lienzo.requestPaint() }
                property real e: 0
                SequentialAnimation on e {
                    PauseAnimation { duration: 250 + cifra.index * 140 }
                    NumberAnimation { from: 0; to: 1; duration: 850; easing.type: Easing.OutBack; easing.overshoot: 1.7 }
                }
                opacity: Math.min(1, e * 2)
                scale: 0.5 + 0.5 * e
                transform: Translate { y: 90 * (1 - cifra.e) }
                Canvas {
                    id: lienzo
                    anchors.fill: parent
                    onPaint: {
                        var c = getContext("2d")
                        c.reset()
                        var h = height, y0 = -((n.fase + cifra.index / 7) % 1) * h * 2
                        var g = c.createLinearGradient(0, y0, 0, y0 + h * 4)
                        var tonos = ["#0a84ff", "#6e5cff", "#d94fd0", "#ff7a59", "#6e5cff"]
                        for (var i = 0; i <= 10; i++) g.addColorStop(i / 10, tonos[i % 5] )
                        c.fillStyle = g
                        c.font = "800 " + n.tam + "px sans-serif"
                        c.textAlign = "center"
                        c.textBaseline = "alphabetic"
                        c.fillText(cifra.letra, width / 2, h * 0.86)
                    }
                }
            }
        }
    }
}
