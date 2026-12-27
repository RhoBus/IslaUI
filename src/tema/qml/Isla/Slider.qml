import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.Slider {
    id: c
    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset, implicitHandleWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset, implicitHandleHeight + topPadding + bottomPadding)
    padding: 4
    opacity: enabled ? 1 : 0.75
    handle: Item {
        implicitWidth: 30; implicitHeight: 20
        x: c.leftPadding + (c.horizontal ? c.visualPosition * (c.availableWidth - width) : (c.availableWidth - width) / 2)
        y: c.topPadding + (c.horizontal ? (c.availableHeight - height) / 2 : c.visualPosition * (c.availableHeight - height))
        Knob {
            anchors.centerIn: parent
            held: c.pressed
            baseWidth: 30; baseHeight: 20
            border.width: c.visualFocus ? 2 : held ? 1.5 : 0
            border.color: c.visualFocus ? c.palette.highlight : Qt.rgba(1, 1, 1, 0.75)
        }
    }
    background: Rectangle {
        implicitWidth: c.horizontal ? 200 : 6
        implicitHeight: c.horizontal ? 6 : 200
        x: c.leftPadding + (c.horizontal ? 0 : (c.availableWidth - width) / 2)
        y: c.topPadding + (c.horizontal ? (c.availableHeight - height) / 2 : 0)
        width: c.horizontal ? c.availableWidth : implicitWidth
        height: c.horizontal ? implicitHeight : c.availableHeight
        radius: 3
        color: Qt.rgba(1, 1, 1, 0.16)
        scale: c.horizontal && c.mirrored ? -1 : 1
        Rectangle {
            y: c.horizontal ? 0 : c.visualPosition * parent.height
            width: c.horizontal ? c.position * parent.width : parent.width
            height: c.horizontal ? parent.height : c.position * parent.height
            radius: 3
            color: c.palette.highlight
        }
    }
}
