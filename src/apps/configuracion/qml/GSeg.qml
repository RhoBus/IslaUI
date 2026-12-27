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
                Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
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
