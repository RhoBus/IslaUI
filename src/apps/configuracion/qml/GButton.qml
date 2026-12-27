import QtQuick
import QtQuick.Controls.Basic
import Cristal

Button {
    id: b
    property bool primary: false
    implicitHeight: 32
    leftPadding: 14; rightPadding: 14
    focusPolicy: Qt.StrongFocus
    scale: down ? 0.93 : 1
    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
    contentItem: Label {
        text: b.text
        color: b.primary ? Theme.onAccent : Theme.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        opacity: b.enabled ? 1 : 0.5
    }
    background: Rectangle {
        radius: height / 2
        Behavior on color { ColorAnimation { duration: 180 } }
        color: b.primary ? (b.down ? Qt.darker(Theme.accent, 1.15) : Theme.accent) : (b.hovered ? Theme.ctlHover : Theme.ctl)
        border.color: b.visualFocus ? Theme.accent : Theme.line
    }
}
