import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.Switch {
    id: c
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: Math.max(implicitContentHeight + topPadding + bottomPadding, implicitIndicatorHeight + topPadding + bottomPadding)
    padding: 4; spacing: 8
    opacity: enabled ? 1 : 0.75
    indicator: Rectangle {
        implicitWidth: 54; implicitHeight: 24; radius: 12
        x: c.text ? (c.mirrored ? c.width - width - c.rightPadding : c.leftPadding) : c.leftPadding + (c.availableWidth - width) / 2
        y: c.topPadding + (c.availableHeight - height) / 2
        color: c.checked ? "#30d158" : Qt.rgba(1, 1, 1, 0.18)   // verde, como en macOS
        border.width: c.visualFocus ? 2 : 0
        border.color: c.palette.highlight
        Behavior on color { ColorAnimation { duration: 180 } }
        Knob {
            held: c.down
            baseWidth: 32; baseHeight: 20
            x: 2 + c.visualPosition * (parent.width - 32 - 4) + (32 - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            Behavior on x { enabled: !c.down; NumberAnimation { duration: 280; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] } }
        }
    }
    contentItem: CheckLabel {
        leftPadding: c.indicator && !c.mirrored ? c.indicator.width + c.spacing : 0
        rightPadding: c.indicator && c.mirrored ? c.indicator.width + c.spacing : 0
        text: c.text.replace(/&([^\s&])/g, "$1"); font: c.font; color: c.palette.windowText
    }
}
