import QtQuick
import QtQuick.Templates as T
import Cristal

T.Switch {
    id: c
    implicitWidth: 44
    implicitHeight: 26
    focusPolicy: Qt.StrongFocus
    indicator: Rectangle {
        width: 44; height: 26; radius: 13
        color: c.checked ? Theme.accent : Theme.ctl
        border.color: c.visualFocus ? Theme.accent : (c.checked ? "transparent" : Theme.line)
        border.width: c.visualFocus ? 2 : 1
        Behavior on color { ColorAnimation { duration: 220 } }
        Rectangle {
            width: c.down ? 28 : 22; height: 22; radius: 11
            y: 2
            x: c.checked ? parent.width - width - 2 : 2
            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            color: "white"
            border.color: Qt.rgba(0, 0, 0, 0.12)
            Behavior on x { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
        }
    }
}
