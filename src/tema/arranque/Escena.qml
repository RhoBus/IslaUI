// Pantalla de arranque de IslaUI: un punto se estira como la isla, se convierte en el logo
// y aparecen el nombre y la barra de avance, sobre un fondo oscuro con un resplandor suave
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property bool salir: true            // al terminar se desvanece y avisa
    signal terminada()
    readonly property real u: Math.max(0.6, height / 900)

    // las animaciones empiezan cuando la ventana ya tiene tamaño
    property bool ya: false
    Timer { interval: 30; running: root.height > 100; onTriggered: root.ya = true }

    component Resplandor: Shape {
        id: res
        property color tono
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: res.width / 2; centerY: res.height / 2; focalX: centerX; focalY: centerY
                centerRadius: res.width / 2
                GradientStop { position: 0; color: res.tono }
                GradientStop { position: 0.45; color: Qt.alpha(res.tono, res.tono.a * 0.35) }
                GradientStop { position: 1; color: Qt.alpha(res.tono, 0) }
            }
            PathAngleArc { centerX: res.width / 2; centerY: res.height / 2; radiusX: res.width / 2; radiusY: res.height / 2; sweepAngle: 360 }
        }
    }

    Item {
        id: todo
        anchors.fill: parent

        Rectangle { anchors.fill: parent; color: "#050508" }

        Item {
            id: centro
            x: root.width / 2; y: root.height * 0.41

            // luz de fondo que respira
            Item {
                id: luz
                opacity: 0
                Resplandor { width: 760 * root.u; height: width; x: -width * 0.62; y: -height * 0.58; tono: "#382f7bff" }
                Resplandor { width: 680 * root.u; height: width; x: -width * 0.36; y: -height * 0.40; tono: "#2e9a3fe0" }
                SequentialAnimation on scale {
                    running: root.ya; loops: Animation.Infinite
                    NumberAnimation { from: 1; to: 1.08; duration: 1800; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 1.08; to: 1; duration: 1800; easing.type: Easing.InOutSine }
                }
            }

            // onda al formarse el logo
            Rectangle {
                id: onda
                property real r: 0
                width: (132 + 190 * r) * root.u; height: width; radius: width * 0.34
                anchors.centerIn: parent
                color: "transparent"
                border.width: 1.5 * root.u; border.color: "#8fc4ff"
                opacity: 0
            }

            // la isla: punto, píldora y por último la forma del logo
            Rectangle {
                id: isla
                anchors.centerIn: parent
                property real an: 0
                property real al: 0
                width: an * root.u; height: al * root.u
                radius: Math.min(width, height) / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: "#5ee7ff" }
                    GradientStop { position: 0.5; color: "#2f7bff" }
                    GradientStop { position: 1; color: "#5b2fd6" }
                }
            }

            Image {
                id: logo
                anchors.centerIn: parent
                width: 132 * root.u; height: width
                sourceSize: Qt.size(384, 384)
                source: "images/islaui.svg"
                smooth: true; mipmap: true
                opacity: 0; scale: 0.9
            }
        }

        Text {
            id: nombre
            anchors.horizontalCenter: parent.horizontalCenter
            property real baja: 14
            y: centro.y + (108 + baja) * root.u
            text: "IslaUI"
            color: "#f5f5f7"
            font.pixelSize: 38 * root.u; font.weight: Font.DemiBold; font.letterSpacing: 1.5 * root.u
            opacity: 0
        }

        Rectangle {
            id: riel
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.height * 0.73
            width: 220 * root.u; height: Math.max(4, 5 * root.u); radius: height / 2
            color: "#1fffffff"
            opacity: 0
            Rectangle {
                id: avance
                property real f: 0
                width: Math.max(height, parent.width * f); height: parent.height; radius: height / 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#5ee7ff" }
                    GradientStop { position: 0.55; color: "#4f86ff" }
                    GradientStop { position: 1; color: "#b35cf0" }
                }
            }
        }

        // secuencia de entrada
        SequentialAnimation {
            running: root.ya
            // nace el punto
            ParallelAnimation {
                NumberAnimation { target: isla; property: "an"; from: 0; to: 30; duration: 260; easing.type: Easing.OutBack }
                NumberAnimation { target: isla; property: "al"; from: 0; to: 30; duration: 260; easing.type: Easing.OutBack }
            }
            // se estira como la isla
            ParallelAnimation {
                NumberAnimation { target: isla; property: "an"; to: 196; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
                NumberAnimation { target: isla; property: "al"; to: 50; duration: 420; easing.type: Easing.OutCubic }
            }
            PauseAnimation { duration: 120 }
            // y toma la forma del logo
            ParallelAnimation {
                NumberAnimation { target: isla; property: "an"; to: 112; duration: 430; easing.type: Easing.InOutCubic }
                NumberAnimation { target: isla; property: "al"; to: 112; duration: 430; easing.type: Easing.OutBack }
                NumberAnimation { target: isla; property: "radius"; to: 34 * root.u; duration: 430; easing.type: Easing.InOutCubic }
                SequentialAnimation {
                    PauseAnimation { duration: 220 }
                    ParallelAnimation {
                        NumberAnimation { target: logo; property: "opacity"; to: 1; duration: 300 }
                        NumberAnimation { target: logo; property: "scale"; to: 1; duration: 480; easing.type: Easing.OutBack; easing.overshoot: 2 }
                    }
                }
            }
            ScriptAction { script: isla.visible = false }
            ParallelAnimation {
                NumberAnimation { target: onda; property: "r"; from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
                NumberAnimation { target: onda; property: "opacity"; from: 0.7; to: 0; duration: 900 }
                NumberAnimation { target: luz; property: "opacity"; to: 1; duration: 900 }
                SequentialAnimation {
                    PauseAnimation { duration: 100 }
                    ParallelAnimation {
                        NumberAnimation { target: nombre; property: "opacity"; to: 1; duration: 500 }
                        NumberAnimation { target: nombre; property: "baja"; to: 0; duration: 600; easing.type: Easing.OutCubic }
                    }
                }
            }
        }

        SequentialAnimation {
            running: root.ya
            PauseAnimation { duration: 1500 }
            NumberAnimation { target: riel; property: "opacity"; to: 1; duration: 300 }
            NumberAnimation { target: avance; property: "f"; to: 0.7; duration: 1500; easing.type: Easing.InOutSine }
            NumberAnimation { target: avance; property: "f"; to: 1; duration: 950; easing.type: Easing.InOutCubic }
        }
    }

    // salida: se acerca, se desvanece y deja ver el escritorio
    SequentialAnimation {
        running: root.salir && root.ya
        PauseAnimation { duration: 4400 }
        ParallelAnimation {
            NumberAnimation { target: todo; property: "opacity"; to: 0; duration: 600; easing.type: Easing.InOutQuad }
            NumberAnimation { target: todo; property: "scale"; to: 1.06; duration: 600; easing.type: Easing.InCubic }
        }
        ScriptAction { script: root.terminada() }
    }
}
