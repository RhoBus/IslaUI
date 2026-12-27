import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.ToolButton {
    id: c
    implicitWidth: Math.max(implicitBackgroundWidth, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight, implicitContentHeight + topPadding + bottomPadding)
    padding: 6; spacing: 6
    icon.width: 18; icon.height: 18
    opacity: enabled ? 1 : 0.75
    contentItem: IconLabel {
        spacing: c.spacing; mirrored: c.mirrored; display: c.display; font: c.font
        icon: c.icon; color: c.highlighted ? "white" : c.palette.buttonText
        text: c.text.replace(/&([^\s&])/g, "$1")
    }
    background: Glass {
        implicitWidth: 32; implicitHeight: 32
        visible: c.down || c.checked || c.hovered
        tint: c.highlighted ? c.palette.highlight : "transparent"
        level: c.down || c.checked ? 2 : c.hovered ? 1 : 0
        focusRing: c.visualFocus ? c.palette.highlight : "transparent"
    }
}
