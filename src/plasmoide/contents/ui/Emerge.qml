// Una pieza que crece desde el icono: ox es la x del icono en el panel; (px, py), el sitio de la pieza
import QtQuick

Scale {
    property real v: 1
    property real ox: 0
    property real px: 0
    property real py: 0
    origin.x: ox - px
    origin.y: -py
    xScale: 0.7 + 0.3 * v
    yScale: xScale
}
