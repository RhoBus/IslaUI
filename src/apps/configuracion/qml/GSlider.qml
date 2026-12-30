import QtQuick
import QtQuick.Templates as T
import Cristal

// Deslizador de vidrio: riel fino, relleno de acento y perilla en forma de
// cápsula que se agranda y se vuelve translúcida mientras se arrastra.
// Si los pasos son pocos, dibuja marcas debajo del riel.
T.Slider {
    id: c
    implicitWidth: 220
    implicitHeight: 30
    focusPolicy: Qt.StrongFocus
    readonly property int steps: stepSize > 0 ? Math.round((to - from) / stepSize) : 0
    readonly property bool ticks: steps > 1 && steps <= 12

    background: Item {
        x: c.leftPadding
        width: c.availableWidth
        height: c.height

        // riel
        Rectangle {
            id: track
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: c.ticks ? -3 : 0
            width: parent.width
            height: 6
            radius: 3
            color: Theme.ctl
            border.color: Theme.line
            Rectangle {
                width: Math.max(height, c.visualPosition * parent.width)
                height: parent.height
                radius: 3
                color: Theme.accent
            }
        }
        // marcas de paso
        Repeater {
            model: c.ticks ? c.steps + 1 : 0
            delegate: Rectangle {
                x: (track.width - 14) * index / c.steps + 7 - width / 2
                y: track.y + track.height + 5
                width: 2; height: 4; radius: 1
                color: Theme.sub
                opacity: 0.6
            }
        }
    }

    handle: Item {
        id: knob
        readonly property bool big: c.pressed
        width: big ? 40 : 30
        height: big ? 26 : 20
        x: c.leftPadding + c.visualPosition * (c.availableWidth - 30) + 15 - width / 2
        y: (c.height - height) / 2 + (c.ticks ? -3 : 0)
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.222, 0.12, 0.422, 0.173, 0.688, 0.227, 0.909, 0.28, 1.006, 0.347, 1.128, 0.413, 1.1, 0.48, 1.07, 0.56, 1.034, 0.64, 1, 0.72, 0.993, 0.813, 0.986, 0.907, 1, 1, 1] } }
        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.222, 0.12, 0.422, 0.173, 0.688, 0.227, 0.909, 0.28, 1.006, 0.347, 1.128, 0.413, 1.1, 0.48, 1.07, 0.56, 1.034, 0.64, 1, 0.72, 0.993, 0.813, 0.986, 0.907, 1, 1, 1] } }

        // sombra suave
        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 2; anchors.bottomMargin: -2
            radius: height / 2
            color: Qt.rgba(0, 0, 0, Theme.dark ? 0.35 : 0.16)
        }
        // cápsula
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: knob.big ? Qt.rgba(1, 1, 1, Theme.dark ? 0.32 : 0.6) : "white"
            border.width: c.visualFocus ? 2 : 1
            border.color: c.visualFocus ? Theme.accent : Qt.rgba(0, 0, 0, 0.12)
            Behavior on color { ColorAnimation { duration: 140 } }
            // reflejo de vidrio en la mitad superior
            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                height: parent.height / 2 - 2
                radius: height / 2
                color: Qt.rgba(1, 1, 1, knob.big ? 0.45 : 0)
            }
        }
    }
}
