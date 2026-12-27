import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Shapes
import Cristal

// Bienvenida tras actualizar: lo nuevo de esta versión, con entrada escalonada.
Rectangle {
    id: w
    property string version: ""
    property var cosas: []
    signal cerrar()

    color: Qt.rgba(Theme.pal.window.r, Theme.pal.window.g, Theme.pal.window.b, 1)
    property real f: 0                 // entrada
    property real t: 0
    NumberAnimation on f { id: entra; from: 0; to: 1; duration: 1500; easing.type: Easing.Linear }
    FrameAnimation { running: w.visible; onTriggered: w.t += Math.min(frameTime, 0.05) }
    function tramo(a, b) { var x = Math.max(0, Math.min(1, (f - a) / (b - a))); return 1 - Math.pow(1 - x, 3) }
    MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onWheel: e => e.accepted = true }

    Repeater {                          // luces de fondo que flotan
        model: ["#35d6ff", "#6a5cff", "#ff62b8"]
        delegate: Shape {
            required property int index
            required property string modelData
            readonly property color tinta: modelData
            width: 520; height: 520
            x: w.width * [0.12, 0.85, 0.5][index] - 260 + 60 * Math.sin(w.t * 0.5 + index * 2)
            y: w.height * [0.15, 0.3, 0.95][index] - 260 + 50 * Math.cos(w.t * 0.4 + index * 3)
            opacity: w.tramo(0, 0.5)
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: 260; centerY: 260; focalX: 260; focalY: 260; centerRadius: 260
                    GradientStop { position: 0.0; color: Qt.rgba(tinta.r, tinta.g, tinta.b, 0.30) }
                    GradientStop { position: 1.0; color: Qt.rgba(tinta.r, tinta.g, tinta.b, 0) }
                }
                PathAngleArc { centerX: 260; centerY: 260; radiusX: 260; radiusY: 260; startAngle: 0; sweepAngle: 360 }
            }
        }
    }

    Column {
        id: cabeza
        anchors.horizontalCenter: parent.horizontalCenter
        y: 44 + 24 * (1 - w.tramo(0, 0.45))
        opacity: w.tramo(0, 0.45)
        spacing: 2
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Te damos la bienvenida a"; color: Theme.sub; font.pixelSize: 17 }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: "IslaUI " + w.version; color: Theme.text; font.pixelSize: 44; font.weight: Font.Bold }
    }

    ListView {
        anchors { top: cabeza.bottom; bottom: boton.top; horizontalCenter: parent.horizontalCenter; topMargin: 26; bottomMargin: 20 }
        width: Math.min(parent.width - 80, 560)
        clip: true
        spacing: 10
        model: w.cosas
        boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle {
            id: ficha
            required property var modelData
            required property int index
            readonly property real e: w.tramo(0.2 + Math.min(index, 6) * 0.09, 0.55 + Math.min(index, 6) * 0.09)
            width: ListView.view.width
            height: Math.max(72, textos.implicitHeight + 28)
            radius: 18
            color: Theme.card; border.color: Theme.edge
            opacity: e
            transform: Translate { y: 40 * (1 - ficha.e) }
            Rectangle {
                x: 16; anchors.verticalCenter: parent.verticalCenter
                width: 42; height: 42; radius: 13
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.lighter(ficha.modelData.color || "#0a84ff", 1.25) }
                    GradientStop { position: 1; color: ficha.modelData.color || "#0a84ff" }
                }
                Label { anchors.centerIn: parent; text: "✦"; color: "white"; font.pixelSize: 20 }
            }
            Column {
                id: textos
                x: 72; anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 90
                spacing: 3
                Label { width: parent.width; wrapMode: Text.WordWrap; text: ficha.modelData.titulo || ""; color: Theme.text; font.pixelSize: 15; font.weight: Font.DemiBold }
                Label { width: parent.width; wrapMode: Text.WordWrap; text: ficha.modelData.texto || ""; color: Theme.sub; font.pixelSize: 13 }
            }
        }
    }

    GButton {
        id: boton
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 30
        width: 220; implicitHeight: 42
        primary: true; text: "Continuar"
        opacity: w.tramo(0.6, 1)
        onClicked: w.cerrar()
    }
}
