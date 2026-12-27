import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.ProgressBar {
    id: c
    implicitWidth: implicitBackgroundWidth
    implicitHeight: implicitBackgroundHeight
    background: Rectangle { implicitWidth: 200; implicitHeight: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.16) }
    contentItem: Item {
        implicitHeight: 6
        clip: true
        Rectangle {
            id: bar
            height: parent.height; radius: 3; color: c.palette.highlight
            width: c.indeterminate ? parent.width * 0.3 : c.visualPosition * parent.width
            NumberAnimation on x {
                running: c.indeterminate && c.visible; loops: Animation.Infinite
                from: -bar.width; to: c.width; duration: 1100
            }
            onWidthChanged: if (!c.indeterminate) x = 0
        }
    }
}
