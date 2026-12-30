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
            Behavior on width { NumberAnimation { duration: 170; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] } }
            color: "white"
            border.color: Qt.rgba(0, 0, 0, 0.12)
            Behavior on x { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] } }
        }
    }
}
