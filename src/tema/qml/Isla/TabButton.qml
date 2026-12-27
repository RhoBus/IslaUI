import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.TabButton {
    id: c
    implicitWidth: Math.max(implicitBackgroundWidth, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight, implicitContentHeight + topPadding + bottomPadding)
    padding: 5; horizontalPadding: 14; spacing: 6
    icon.width: 16; icon.height: 16
    contentItem: IconLabel {
        spacing: c.spacing; mirrored: c.mirrored; display: c.display; font: c.font
        icon: c.icon; color: c.palette.buttonText
        text: c.text.replace(/&([^\s&])/g, "$1")
    }
    background: Rectangle {
        implicitHeight: 28; radius: 11
        color: Qt.rgba(1, 1, 1, c.checked ? 0.18 : c.hovered ? 0.07 : 0)
    }
}
