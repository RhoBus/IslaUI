import QtQuick
import QtQuick.Controls.Basic
import Cristal

// Control segmentado. pairs = [[texto, valor], ...]
Rectangle {
    id: s
    property var pairs: []
    property var value
    signal picked(var v)
    implicitWidth: row.implicitWidth + 4
    implicitHeight: 32
    radius: height / 2
    color: Theme.ctl
    Row {
        id: row
        anchors.centerIn: parent
        Repeater {
            model: s.pairs
            delegate: AbstractButton {
                id: b
                property bool on: String(s.value) === String(modelData[1])
                implicitWidth: lbl.implicitWidth + 24
                implicitHeight: 28
                focusPolicy: Qt.StrongFocus
                scale: down ? 0.93 : 1
                Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.222, 0.12, 0.422, 0.173, 0.688, 0.227, 0.909, 0.28, 1.006, 0.347, 1.128, 0.413, 1.1, 0.48, 1.07, 0.56, 1.034, 0.64, 1, 0.72, 0.993, 0.813, 0.986, 0.907, 1, 1, 1] } }
                onClicked: { s.value = modelData[1]; s.picked(modelData[1]) }
                background: Rectangle {
                    radius: height / 2
                    Behavior on color { ColorAnimation { duration: 200 } }
                    color: b.on ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.22) : "white") : (b.hovered ? Theme.ctl : "transparent")
                    border.color: b.visualFocus ? Theme.accent : "transparent"
                }
                contentItem: Label {
                    id: lbl
                    text: modelData[0]
                    color: Theme.text
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.weight: b.on ? Font.DemiBold : Font.Normal
                }
            }
        }
    }
}
