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
    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.222, 0.12, 0.422, 0.173, 0.688, 0.227, 0.909, 0.28, 1.006, 0.347, 1.128, 0.413, 1.1, 0.48, 1.07, 0.56, 1.034, 0.64, 1, 0.72, 0.993, 0.813, 0.986, 0.907, 1, 1, 1] } }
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
