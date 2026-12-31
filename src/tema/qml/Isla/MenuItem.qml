import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.MenuItem {
    id: c
    implicitWidth: Math.max(implicitBackgroundWidth, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight, implicitContentHeight + topPadding + bottomPadding)
    padding: 6; leftPadding: 10; rightPadding: 14; spacing: 8
    icon.width: 16; icon.height: 16
    opacity: enabled ? 1 : 0.75
    // el menú es siempre oscuro (Sheet): con el color de texto del sistema había opciones que no se veían
    readonly property color ink: highlighted ? "white" : "#f2f2f5"
    contentItem: IconLabel {
        leftPadding: c.checkable ? 20 : 0
        rightPadding: c.subMenu ? 18 : 0
        spacing: c.spacing; mirrored: c.mirrored; display: c.display; alignment: Qt.AlignLeft
        icon: c.icon; font: c.font; color: c.ink
        text: c.text.replace(/&([^\s&])/g, "$1")
    }
    indicator: Text {
        x: 10; y: (c.height - height) / 2
        visible: c.checked; text: "✓"; color: c.ink
    }
    arrow: Text {
        x: c.width - width - 10; y: (c.height - height) / 2
        visible: c.subMenu; text: "›"; color: c.ink; font.pixelSize: 16
    }
    background: Rectangle {
        implicitWidth: 170; implicitHeight: 30
        radius: 9
        color: c.highlighted ? c.palette.highlight : "transparent"
    }
}
