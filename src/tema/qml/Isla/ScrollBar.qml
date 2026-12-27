import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.ScrollBar {
    id: c
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: implicitContentHeight + topPadding + bottomPadding
    padding: 2
    visible: policy !== T.ScrollBar.AlwaysOff
    minimumSize: orientation === Qt.Horizontal ? height / width : width / height
    contentItem: Rectangle {
        implicitWidth: c.interactive ? 6 : 3
        implicitHeight: c.interactive ? 6 : 3
        radius: width / 2
        color: Qt.rgba(1, 1, 1, c.pressed ? 0.55 : c.hovered ? 0.42 : 0.26)
        opacity: c.policy === T.ScrollBar.AlwaysOn || c.size < 1.0 ? 1 : 0
    }
}
