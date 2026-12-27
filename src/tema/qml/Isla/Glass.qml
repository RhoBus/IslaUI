// El material de Isla: velo blanco translúcido, brillo arriba y filo fino
import QtQuick

Rectangle {
    id: g
    property color tint: "transparent"
    property int level: 0
    property color focusRing: "transparent"
    readonly property bool tinted: tint.a > 0
    radius: height > 48 ? 14 : height / 2
    color: tinted ? (level === 2 ? Qt.darker(tint, 1.18) : level === 1 ? Qt.lighter(tint, 1.1) : tint)
                  : Qt.rgba(1, 1, 1, [0.12, 0.18, 0.24][level])
    border.width: focusRing.a > 0 ? 2 : 1
    border.color: focusRing.a > 0 ? focusRing : Qt.rgba(1, 1, 1, 0.10)
}
