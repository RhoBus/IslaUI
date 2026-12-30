import QtQuick
import QtQuick.Shapes
import Cristal

// Píldora de vidrio líquido: crece al aparecer y de vez en cuando la cruza un destello.
// Las luces y el destello son rellenos con la forma exacta de la píldora: nada se sale
// ni se ve como un recuadro.
Item {
    id: p
    property real ancho: 440
    property real alto: 92
    property var colores: ["#35d6ff", "#6a5cff", "#ff62b8"]
    default property alias dentro: contenido.data
    implicitWidth: ancho; implicitHeight: alto

    property real t: 0
    FrameAnimation { running: p.visible; onTriggered: p.t += Math.min(frameTime, 0.05) }

    function capsula(w, h) {
        var r = Math.min(w, h) / 2
        return "M " + r + " 0 H " + (w - r) + " A " + r + " " + r + " 0 0 1 " + (w - r) + " " + h
             + " H " + r + " A " + r + " " + r + " 0 0 1 " + r + " 0 Z"
    }

    Rectangle {
        id: vidrio
        anchors.centerIn: parent
        width: p.ancho; height: p.alto; radius: height / 2
        color: Theme.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.38)
        ParallelAnimation {
            running: true
            NumberAnimation { target: vidrio; property: "width"; from: 132; to: p.ancho; duration: 900; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
            NumberAnimation { target: vidrio; property: "height"; from: 38; to: p.alto; duration: 900; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        }
        readonly property string forma: p.capsula(width, height)

        // luces de colores por dentro del vidrio
        Repeater {
            model: 3
            delegate: Shape {
                id: luz
                required property int index
                property color tinta: p.colores[index]
                Behavior on tinta { ColorAnimation { duration: 700 } }
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: RadialGradient {
                        centerX: vidrio.width * [0.28, 0.5, 0.72][luz.index] + 24 * Math.sin(p.t * 0.8 + luz.index * 2)
                        centerY: vidrio.height / 2 + 12 * Math.cos(p.t * 0.6 + luz.index * 3)
                        focalX: centerX; focalY: centerY
                        centerRadius: vidrio.height * 0.95
                        GradientStop { position: 0.0; color: Qt.rgba(luz.tinta.r, luz.tinta.g, luz.tinta.b, 0.42) }
                        GradientStop { position: 0.5; color: Qt.rgba(luz.tinta.r, luz.tinta.g, luz.tinta.b, 0.18) }
                        GradientStop { position: 1.0; color: Qt.rgba(luz.tinta.r, luz.tinta.g, luz.tinta.b, 0) }
                    }
                    PathSvg { path: vidrio.forma }
                }
            }
        }
        // brillo del borde de arriba y el destello que cruza en diagonal
        Rectangle {
            anchors { fill: parent; margins: 1 }
            radius: height / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.dark ? 0.14 : 0.55) }
                GradientStop { position: 0.3; color: "#00ffffff" }
                GradientStop { position: 0.75; color: "#00ffffff" }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, Theme.dark ? 0.07 : 0.35) }
            }
        }
        Shape {
            id: destello
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            property real x0: -200
            SequentialAnimation on x0 {
                loops: Animation.Infinite; running: p.visible
                PauseAnimation { duration: 2400 }
                NumberAnimation { from: -200; to: p.ancho + 60; duration: 1900; easing.type: Easing.InOutSine }
            }
            ShapePath {
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: destello.x0; y1: 0
                    x2: destello.x0 + 140; y2: 50
                    GradientStop { position: 0.0; color: "#00ffffff" }
                    GradientStop { position: 0.5; color: Theme.dark ? "#1cffffff" : "#70ffffff" }
                    GradientStop { position: 1.0; color: "#00ffffff" }
                }
                PathSvg { path: vidrio.forma }
            }
        }
        Rectangle {
            anchors.fill: parent; radius: height / 2; color: "transparent"
            border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.9)
        }
        Item {
            id: contenido
            anchors.fill: parent
            NumberAnimation on opacity { from: 0; to: 1; duration: 1100; easing.type: Easing.InQuad }
        }
    }
}
