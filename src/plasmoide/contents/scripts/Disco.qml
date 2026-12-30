// El disco con la portada impresa; gira mientras suena.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

Item {
    id: disco
    property string portada: ""
    property bool mover: false
    property bool impreso: true         // en 3D el disco y sus destellos van en láminas separadas
    property bool luz: true
    property real giro: 0
    property real brillo: 0             // el destello de colores se mueve con la inclinación
    NumberAnimation on giro {
        from: 0; to: 360; duration: 9000; loops: Animation.Infinite
        running: disco.visible; paused: running && !disco.mover
    }
    Item {
        anchors.fill: parent
        visible: disco.impreso
        rotation: disco.giro
        Rectangle { id: redondo; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
        Image {
            anchors.fill: parent
            source: disco.portada
            sourceSize: Qt.size(800, 800); asynchronous: true; smooth: true; mipmap: true
            fillMode: Image.PreserveAspectCrop
            layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
            layer.effect: MultiEffect { maskEnabled: true; maskSource: redondo; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }
        }
    }
    // aro plateado de la orilla
    Rectangle { visible: disco.impreso; anchors.fill: parent; radius: width / 2; color: "transparent"; border.width: Math.max(2, width * 0.012); border.color: "#b8e6e8ee"; antialiasing: true }
    // destellos de colores, como en un CD de verdad; no giran: la luz se queda donde está
    Shape {
        visible: disco.luz
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: ConicalGradient {
                centerX: disco.width / 2; centerY: disco.height / 2; angle: 40 + disco.brillo
                GradientStop { position: 0.00; color: "#00ffffff" }
                GradientStop { position: 0.07; color: "#2c7ad7ff" }
                GradientStop { position: 0.11; color: "#40ffffff" }
                GradientStop { position: 0.15; color: "#2cffb0e0" }
                GradientStop { position: 0.24; color: "#00ffffff" }
                GradientStop { position: 0.52; color: "#00ffffff" }
                GradientStop { position: 0.60; color: "#26fff3a0" }
                GradientStop { position: 0.65; color: "#30ffffff" }
                GradientStop { position: 0.74; color: "#00ffffff" }
                GradientStop { position: 1.00; color: "#00ffffff" }
            }
            PathAngleArc { centerX: disco.width / 2; centerY: disco.height / 2; radiusX: disco.width / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
    }
    // centro: aro oscuro, plástico transparente y los dientes que sujetan el disco
    Rectangle {
        id: eje
        visible: disco.impreso
        anchors.centerIn: parent; width: parent.width * 0.29; height: width; radius: width / 2
        color: "#d6121214"; border.width: 2; border.color: "#80ffffff"; antialiasing: true
        Rectangle { anchors.centerIn: parent; width: parent.width * 0.78; height: width; radius: width / 2; color: "transparent"; border.width: 1; border.color: "#30ffffff" }
        Rectangle {
            anchors.centerIn: parent; width: parent.width * 0.5; height: width; radius: width / 2
            color: "#40ffffff"; border.width: 1; border.color: "#99ffffff"
            Repeater {
                model: 10
                delegate: Item {
                    required property int index
                    anchors.fill: parent; rotation: index * 36
                    Rectangle { x: parent.width / 2 - width / 2; y: parent.height * 0.1; width: parent.width * 0.075; height: parent.height * 0.26; radius: width / 2; color: "#8c101014" }
                }
            }
            Rectangle { anchors.centerIn: parent; width: parent.width * 0.26; height: width; radius: width / 2; color: "#a0141416"; border.width: 1; border.color: "#73ffffff" }
        }
    }
}
