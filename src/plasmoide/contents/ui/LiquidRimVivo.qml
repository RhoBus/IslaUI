// El mismo filo de vidrio que LiquidRim, para superficies que cambian de tamaño a cada fotograma
// (la repisa del dock, las tarjetas y gotas que crecen): es una forma que dibuja la gráfica, no un Canvas que el
// procesador tiene que volver a pintar entero.
import QtQuick
import QtQuick.Shapes

Shape {
    id: rim
    property real radius: 24
    property real k: 1       // intensidad del filo
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    readonly property real a1: Math.min(1, 0.55 * k)
    readonly property real a2: Math.min(1, 0.35 * k)

    function caja(i, r) {
        var x1 = i, y1 = i, x2 = width - i, y2 = height - i
        r = Math.max(0.5, Math.min(r, (x2 - x1) / 2, (y2 - y1) / 2))
        var a = " A " + r + " " + r + " 0 0 1 "
        return "M " + (x1 + r) + " " + y1 + " H " + (x2 - r) + a + x2 + " " + (y1 + r) + " V " + (y2 - r) + a + (x2 - r) + " " + y2
             + " H " + (x1 + r) + a + x1 + " " + (y2 - r) + " V " + (y1 + r) + a + (x1 + r) + " " + y1 + " Z "
    }

    ShapePath {
        strokeColor: "transparent"
        strokeWidth: -1
        fillRule: ShapePath.OddEvenFill          // un anillo de 1 px: el borde de fuera menos el de dentro
        fillGradient: LinearGradient {
            x1: 0; y1: 0
            x2: Math.min(rim.width, rim.height * 2); y2: rim.height
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, rim.a1) }
            GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, rim.a1 * 0.12) }
            GradientStop { position: 0.65; color: Qt.rgba(1, 1, 1, rim.a2 * 0.10) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, rim.a2) }
        }
        PathSvg { path: rim.width < 8 || rim.height < 8 ? "" : rim.caja(0.1, rim.radius - 0.1) + rim.caja(1.1, rim.radius - 1.1) }
    }
}
