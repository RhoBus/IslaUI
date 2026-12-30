import QtQuick
import QtQuick.Shapes

// Tres nubes de color. Flotan despacio; con "ronda" dan vueltas unas tras otras.
Item {
    id: n
    property var colores: ["#35d6ff", "#6a5cff", "#ff62b8"]
    property real fuerza: 0.36
    property bool ronda: false
    property real nube: Math.min(width, height)
    property real t: 0
    property real giro: 0
    property real r: ronda ? 1 : 0
    Behavior on r { NumberAnimation { duration: 800; easing.type: Easing.InOutCubic } }
    Behavior on fuerza { NumberAnimation { duration: 600 } }
    FrameAnimation {
        running: n.visible
        onTriggered: { var dt = Math.min(frameTime, 0.05); n.t += dt; n.giro = (n.giro + dt * 2.6 * n.r) % (2 * Math.PI) }
    }
    Repeater {
        model: 3
        delegate: Shape {
            id: s
            required property int index
            property color tinta: n.colores[index]
            Behavior on tinta { ColorAnimation { duration: 700 } }
            readonly property real a: n.giro + index * 2.094
            width: n.nube; height: n.nube
            x: n.width * [0.3, 0.5, 0.7][index] - width / 2
               + (1 - n.r) * 22 * Math.sin(n.t * 0.8 + index * 2) + n.r * (n.width * [0.2, 0, -0.2][index] + 70 * Math.cos(a))
            y: n.height / 2 - height / 2
               + (1 - n.r) * 14 * Math.cos(n.t * 0.6 + index * 3) + n.r * 50 * Math.sin(a)
            scale: 1 + 0.08 * Math.sin(n.t * 0.9 + index) + 0.14 * n.r
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: s.width / 2; centerY: s.height / 2; focalX: centerX; focalY: centerY; centerRadius: s.width / 2
                    GradientStop { position: 0.0; color: Qt.rgba(s.tinta.r, s.tinta.g, s.tinta.b, Math.min(1, n.fuerza * 1.5)) }
                    GradientStop { position: 0.45; color: Qt.rgba(s.tinta.r, s.tinta.g, s.tinta.b, n.fuerza * 0.75) }
                    GradientStop { position: 1.0; color: Qt.rgba(s.tinta.r, s.tinta.g, s.tinta.b, 0) }
                }
                PathAngleArc { centerX: s.width / 2; centerY: s.height / 2; radiusX: s.width / 2; radiusY: s.width / 2; startAngle: 0; sweepAngle: 360 }
            }
        }
    }
}
