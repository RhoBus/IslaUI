import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.CheckBox {
    id: c
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: Math.max(implicitContentHeight + topPadding + bottomPadding, implicitIndicatorHeight + topPadding + bottomPadding)
    padding: 4; spacing: 8
    opacity: enabled ? 1 : 0.75
    indicator: Rectangle {
        implicitWidth: 18; implicitHeight: 18; radius: 5
        x: c.text ? (c.mirrored ? c.width - width - c.rightPadding : c.leftPadding) : c.leftPadding + (c.availableWidth - width) / 2
        y: c.topPadding + (c.availableHeight - height) / 2
        readonly property bool on: c.checkState !== Qt.Unchecked
        color: on ? c.palette.highlight : Qt.rgba(1, 1, 1, c.down ? 0.18 : 0.10)
        border.width: c.visualFocus ? 2 : 1
        border.color: c.visualFocus ? c.palette.highlight : Qt.rgba(1, 1, 1, 0.22)
        Text {
            anchors.centerIn: parent; visible: parent.on
            text: c.checkState === Qt.PartiallyChecked ? "–" : "✓"
            color: "white"; font.pixelSize: 13; font.bold: true
        }
    }
    contentItem: CheckLabel {
        leftPadding: c.indicator && !c.mirrored ? c.indicator.width + c.spacing : 0
        rightPadding: c.indicator && c.mirrored ? c.indicator.width + c.spacing : 0
        text: c.text.replace(/&([^\s&])/g, "$1"); font: c.font; color: c.palette.windowText
    }
}
