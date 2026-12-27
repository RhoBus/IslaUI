// El "cuello" líquido entre la orilla de la pantalla y la gota que se desprende, con su desenfoque
import QtQuick
import QtQuick.Shapes

Item {
    id: nk
    property real cx: 0        // centro de la gota
    property real cy: 0
    property real r: 19        // su radio
    property real n: 0         // 1 = unida a la orilla, 0 = ya suelta
    property color tint: "white"
    property bool blurred: true
    readonly property real q: r * 0.7071                 // donde se une al círculo (a 45°)
    readonly property real px: cx - q
    readonly property real a: r * 1.7 * n                // ancho de la base en la orilla
    readonly property real t: r * 0.85 * n * n           // grosor en la mitad
    readonly property real mx: px * 0.5
    visible: n > 0.02 && px > 1

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: nk.tint
            PathSvg {
                path: "M 0 " + (nk.cy - nk.a)
                    + " C " + nk.mx * 0.55 + " " + (nk.cy - nk.a * 0.45) + " " + nk.mx + " " + (nk.cy - nk.t) + " " + nk.px + " " + (nk.cy - nk.q)
                    + " A " + nk.r + " " + nk.r + " 0 0 0 " + nk.px + " " + (nk.cy + nk.q)
                    + " C " + nk.mx + " " + (nk.cy + nk.t) + " " + nk.mx * 0.55 + " " + (nk.cy + nk.a * 0.45) + " 0 " + (nk.cy + nk.a)
                    + " Z"
            }
        }
    }
    // Frost desenfoca rectángulos redondeados: unas piezas invisibles siguen la forma del cuello
    Repeater {
        model: [ { at: 0.08, k: 0.85 }, { at: 0.3, k: 0.4 }, { at: 0.55, k: 0.15 }, { at: 0.8, k: 0.35 } ]
        delegate: Item {
            required property var modelData
            property bool isGlass: nk.blurred
            readonly property real radius: height / 2
            readonly property real half: nk.t + (nk.a - nk.t) * modelData.k * 0.8
            width: Math.max(2, nk.px * 0.3)
            height: Math.max(2, 2 * half * 0.85)
            x: nk.px * modelData.at
            y: nk.cy - height / 2
        }
    }
}
