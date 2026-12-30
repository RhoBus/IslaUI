// Un estuche de CD de plástico transparente, con su lomo y su disco. «apertura» 0…1 saca la tapa con las canciones.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Shapes

Item {
    id: caja
    property string portada: ""
    property string album: ""
    property string artista: ""
    property var canciones: []
    property string sonandoRuta: ""
    property real lado: 300
    property real apertura: 0
    property bool girar: false          // el disco de lo que suena da vueltas
    property color tinte: "#e8f4ff"     // el color de la portada, para el cristal
    property real giroX: 0              // cuánto está inclinado el estuche (grados): de aquí sale la profundidad
    property real giroY: 0
    signal tocar(int i)
    signal pulsado()

    readonly property real lomo: lado * 0.092
    readonly property real fondo: lado * 0.11                                   // grosor de la caja
    // cuánto se ve corrido lo que está al fondo respecto de la tapa
    readonly property real px: -fondo * Math.tan(giroY * Math.PI / 180)
    readonly property real py: fondo * Math.tan(giroX * Math.PI / 180)
    width: lomo + lado * (1 + apertura)
    height: lado

    // una arista de plástico: un hilo de luz entre dos puntos
    component Arista: Rectangle {
        property real x1; property real y1; property real x2; property real y2
        x: x1; y: y1 - height / 2; height: 1.6; antialiasing: true; color: "#8cffffff"
        width: Math.hypot(x2 - x1, y2 - y1)
        rotation: Math.atan2(y2 - y1, x2 - x1) * 180 / Math.PI; transformOrigin: Item.Left
    }
    // los aros de las esquinas, donde se meten los dedos
    component Aros: Item {
        id: aros
        property color tinta: "#59ffffff"
        Repeater {
            model: 4
            delegate: Shape {
                required property int index
                width: aros.width; height: aros.height
                rotation: index * 90
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: aros.tinta; strokeWidth: 1.4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: caja.lado * 0.125; centerY: caja.lado * 0.125; radiusX: caja.lado * 0.09; radiusY: radiusX; startAngle: 100; sweepAngle: 250 }
                }
                ShapePath {
                    strokeColor: aros.tinta; strokeWidth: 1; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: caja.lado * 0.125; centerY: caja.lado * 0.125; radiusX: caja.lado * 0.07; radiusY: radiusX; startAngle: 110; sweepAngle: 230 }
                }
            }
        }
    }

    function reloj(ms) { var s = Math.floor(ms / 1000), x = s % 60; return Math.floor(s / 60) + ":" + (x < 10 ? "0" : "") + x }

    // ---- tapa abierta: el librito con las canciones ----
    Rectangle {
        x: caja.lado * (caja.apertura - 1); width: caja.lado; height: parent.height
        visible: caja.apertura > 0.01
        color: "#e6141012"; radius: 7; clip: true; antialiasing: true
        border.width: 2; border.color: "#66ffffff"
        opacity: Math.min(1, caja.apertura * 2)
        transform: Rotation { origin.x: caja.lado; origin.y: caja.height / 2; axis { x: 0; y: 1; z: 0 }
                              angle: 88 - 74 * Math.min(1, caja.apertura) }
        Item {
            x: 22; y: 20; width: caja.lado - 44; height: caja.lado - 36
            Label { id: titulo; width: parent.width; text: caja.album; color: "white"; font.pixelSize: Math.max(14, caja.lado * 0.045); font.weight: Font.Bold; elide: Text.ElideRight }
            Label { id: datos; anchors.top: titulo.bottom; width: parent.width; text: caja.artista + " · " + caja.canciones.length + (caja.canciones.length === 1 ? " canción" : " canciones"); color: "#8cffffff"; font.pixelSize: 12; elide: Text.ElideRight }
            Rectangle { id: raya; anchors.top: datos.bottom; anchors.topMargin: 10; width: parent.width; height: 1; color: "#22ffffff" }
            ListView {
                anchors.top: raya.bottom; anchors.topMargin: 8; anchors.bottom: parent.bottom; width: parent.width
                clip: true; spacing: 2
                model: caja.canciones
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}
                delegate: AbstractButton {
                    id: fila
                    required property var modelData
                    required property int index
                    readonly property bool esta: modelData.p === caja.sonandoRuta
                    width: ListView.view.width; height: 32
                    hoverEnabled: true; focusPolicy: Qt.NoFocus
                    scale: down ? 0.98 : 1
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    onClicked: caja.tocar(index)
                    background: Rectangle {
                        radius: 8; color: fila.esta ? "#26ffffff" : fila.hovered ? "#14ffffff" : "transparent"
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Rectangle { visible: fila.esta; width: 3; radius: 2; height: parent.height - 12; y: 6; color: "#0a84ff" }
                    }
                    contentItem: Item {
                        Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: fila.esta ? "▶" : fila.modelData.n || fila.index + 1; color: "#80ffffff"; font.pixelSize: 11 }
                        Label { x: 34; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 84; text: fila.modelData.t; color: "white"; font.pixelSize: 13; font.weight: fila.esta ? Font.DemiBold : Font.Normal; elide: Text.ElideRight }
                        Label { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: caja.reloj(fila.modelData.d); color: "#66ffffff"; font.pixelSize: 11 }
                    }
                }
            }
        }
    }

    // ---- la caja: fondo, cantos, disco y tapa, cada cosa a su profundidad ----
    Item {
        id: cuerpo
        x: caja.lado * caja.apertura; width: caja.lomo + caja.lado; height: parent.height

        // cara de atrás
        Item {
            x: caja.px; y: caja.py; width: parent.width; height: parent.height
            Rectangle { anchors.fill: parent; radius: 7; color: Qt.alpha(caja.tinte, 0.2); border.width: 1.5; border.color: Qt.alpha(caja.tinte, 0.7); antialiasing: true }
            Aros { x: caja.lomo; width: caja.lado; height: parent.height; tinta: "#26ffffff" }
        }
        // los cantos que unen la cara de atrás con la de delante
        Rectangle { x: Math.min(0, caja.px); y: 4; width: Math.abs(caja.px); height: parent.height - 8; color: Qt.alpha(caja.tinte, 0.3); visible: caja.px < 0 }
        Rectangle { x: parent.width; y: 4; width: Math.max(0, caja.px); height: parent.height - 8; color: Qt.alpha(caja.tinte, 0.3) }
        Rectangle { x: 4; y: Math.min(0, caja.py); width: parent.width - 8; height: Math.abs(caja.py); color: Qt.alpha(caja.tinte, 0.36); visible: caja.py < 0 }
        Rectangle { x: 4; y: parent.height; width: parent.width - 8; height: Math.max(0, caja.py); color: Qt.alpha(caja.tinte, 0.24) }
        Arista { x1: 2; y1: 2; x2: 2 + caja.px; y2: 2 + caja.py }
        Arista { x1: cuerpo.width - 2; y1: 2; x2: cuerpo.width - 2 + caja.px; y2: 2 + caja.py }
        Arista { x1: 2; y1: cuerpo.height - 2; x2: 2 + caja.px; y2: cuerpo.height - 2 + caja.py }
        Arista { x1: cuerpo.width - 2; y1: cuerpo.height - 2; x2: cuerpo.width - 2 + caja.px; y2: cuerpo.height - 2 + caja.py }

        // el disco, metido dentro; el círculo oscuro de atrás es su canto
        Rectangle {
            x: caja.lomo + (caja.lado - width) / 2 + caja.px * 0.75; y: (parent.height - height) / 2 + caja.py * 0.75
            width: caja.lado * 0.945; height: width; radius: width / 2; color: "#80000000"; antialiasing: true
        }
        Disco {
            x: caja.lomo + (caja.lado - width) / 2 + caja.px * 0.55; y: (parent.height - height) / 2 + caja.py * 0.55
            width: caja.lado * 0.945; height: width; portada: caja.portada; mover: caja.girar
            brillo: caja.giroY * 4
        }

        // lomo
        Rectangle {
            width: caja.lomo; height: parent.height
            color: Qt.tint("#d9121013", Qt.alpha(caja.tinte, 0.3)); radius: 3; antialiasing: true
            border.width: 1; border.color: "#73ffffff"
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -caja.lomo * 0.55
                rotation: 90; spacing: 10
                Label { text: caja.artista.toUpperCase(); color: "white"; font.pixelSize: Math.max(8, caja.lomo * 0.34); font.weight: Font.Bold; elide: Text.ElideRight; width: Math.min(implicitWidth, caja.lado * 0.38) }
                Label { text: caja.album; color: "#c8ffffff"; font.pixelSize: Math.max(8, caja.lomo * 0.32); elide: Text.ElideRight; width: Math.min(implicitWidth, caja.lado * 0.38) }
            }
            Image {
                x: 3; width: parent.width - 6; height: width; y: parent.height - height - 5
                source: caja.portada; sourceSize: Qt.size(96, 96); asynchronous: true; fillMode: Image.PreserveAspectCrop
            }
        }

        // tapa de cristal
        Item {
            id: frente
            x: caja.lomo; width: caja.lado; height: parent.height
            Aros { anchors.fill: parent }
            Item {     // el reflejo se desliza al moverse el estuche
                anchors.fill: parent; clip: true
                Rectangle {
                    width: parent.width * 0.34; height: parent.height * 2
                    x: parent.width * (0.33 + caja.giroY / 34) ; y: -parent.height / 2; rotation: 32
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#00ffffff" }
                        GradientStop { position: 0.5; color: "#24ffffff" }
                        GradientStop { position: 1; color: "#00ffffff" }
                    }
                }
            }
            Rectangle {
                anchors.fill: parent; radius: 7
                gradient: Gradient {
                    GradientStop { position: 0; color: "#22ffffff" }
                    GradientStop { position: 0.28; color: "#00ffffff" }
                    GradientStop { position: 0.75; color: "#00ffffff" }
                    GradientStop { position: 1; color: "#18ffffff" }
                }
            }
            // las pestañas que sujetan la tapa
            Repeater {
                model: [0.2, 0.74]
                delegate: Rectangle { required property real modelData; x: frente.width - 7; y: frente.height * modelData; width: 9; height: frente.height * 0.06; radius: 3; color: "#73ffffff" }
            }
        }
        // bisel: borde brillante doble, como el plástico grueso
        Rectangle { anchors.fill: parent; radius: 7; color: "transparent"; border.width: 1.5; border.color: "#b3ffffff"; antialiasing: true }
        Rectangle { anchors.fill: parent; anchors.margins: 5; radius: 4; color: "transparent"; border.width: 1; border.color: "#38ffffff"; antialiasing: true }
    }
    MouseArea {
        x: caja.lado * caja.apertura; width: caja.lado + caja.lomo; height: parent.height
        cursorShape: Qt.PointingHandCursor
        onClicked: caja.pulsado()
    }
}
