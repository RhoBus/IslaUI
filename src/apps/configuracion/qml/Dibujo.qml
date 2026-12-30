import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Shapes
import Cristal

// Ilustración animada de cada novedad. "tipo" sale de novedades.json.
Rectangle {
    id: d
    property string tipo: ""
    property color tinta: "#0a84ff"
    property real t: 0
    width: 520; height: 320; radius: 32
    clip: true
    color: ({ ventanas: "#31307a", rayo: "#0b55b8", convertir: "#8a5300", notas: "#2a2a36", respaldo: "#14532d", musica: "#7a1030" })[tipo] || Qt.darker(tinta, 1.5)
    FrameAnimation { running: d.visible; onTriggered: d.t += Math.min(frameTime, 0.05) }
    function ciclo(s, retraso) { return (((t - (retraso || 0)) / s) % 1 + 1) % 1 }
    function suave(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x) }
    function rebote(x) { x = Math.max(0, Math.min(1, x)) - 1; return 1 + x * x * (2.7 * x + 1.7) }

    Loader {
        anchors.fill: parent
        sourceComponent: d.tipo === "ventanas" ? ventanas : d.tipo === "rayo" ? rayo : d.tipo === "convertir" ? convertir
                       : d.tipo === "notas" ? notas : d.tipo === "respaldo" ? respaldo : d.tipo === "musica" ? musica : generico
    }

    // una portada dibujada (degradado y un círculo): no usa carátulas de nadie
    component Caratula: Rectangle {
        property color arriba: "#ff8fa3"
        property color abajo: "#fa2d55"
        radius: width * 0.14
        gradient: Gradient { GradientStop { position: 0; color: arriba } GradientStop { position: 1; color: abajo } }
        Rectangle { x: parent.width * 0.46; y: parent.height * 0.16; width: parent.width * 0.38; height: width; radius: width / 2; color: "#40ffffff" }
        Rectangle { x: parent.width * 0.14; y: parent.height * 0.56; width: parent.width * 0.3; height: width; radius: width / 2; color: "#26000000" }
    }
    component Linea: Rectangle { height: 8; radius: height / 2; color: "white"; opacity: 0.85 }
    component Trazo: Shape {
        property string camino: ""
        property color tinta: "white"
        property bool lleno: false
        width: 24; height: 24
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: tinta; strokeWidth: 2; fillColor: lleno ? tinta : "transparent"
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: camino }
        }
    }
    readonly property var tonos: [["#ff8fa3", "#fa2d55"], ["#7de2ff", "#2563eb"], ["#ffd27f", "#f97316"], ["#b9a2ff", "#6a3df0"],
                                  ["#8ff0c0", "#0f9d68"], ["#ff9ad5", "#c026d3"], ["#f4f6ff", "#8e9bb0"], ["#ffe27a", "#d97706"]]
    readonly property string corazon: "M12 20 C5 15 3 12 3 8.500 C3 5.500 5 4 7.500 4 C9.500 4 11 5 12 7 C13 5 14.500 4 16.500 4 C19 4 21 5.500 21 8.500 C21 12 19 15 12 20 Z"

    Component {   // un recorrido por Música: biblioteca, portada viva, CD en 3D, listas y la isla
        id: musica
        Item {
            id: m
            readonly property real dura: 3.2
            readonly property var nombres: ["Tu biblioteca", "Portadas vivas", "Tu CD en 3D", "Listas y favoritos", "Y en la isla"]
            readonly property int escena: Math.floor(d.t / dura) % nombres.length
            readonly property real seg: d.t % dura          // segundos dentro de la escena

            component Escena: Item {
                property int num: 0
                readonly property bool toca: m.escena === num
                width: 520; height: 320
                opacity: toca ? 1 : 0
                visible: opacity > 0.01
                scale: toca ? 1 : 0.94
                x: toca ? 0 : (((num - m.escena + 5) % 5) === 4 ? -60 : 60)
                Behavior on opacity { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 480; easing.type: Easing.OutBack } }
                Behavior on x { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }
            }

            Escena {   // biblioteca: barra lateral, portadas que van apareciendo y reproductor abajo
                num: 0
                Rectangle {
                    x: 36; y: 22; width: 448; height: 240; radius: 20; color: "#33000000"; border.color: "#33ffffff"
                    Row { x: 14; y: 12; spacing: 6
                        Repeater { model: ["#ff5f57", "#febc2e", "#28c840"]
                            delegate: Rectangle { required property string modelData; width: 9; height: 9; radius: 4.5; color: modelData } } }
                    Column {
                        x: 12; y: 34; spacing: 4
                        Repeater {
                            model: ["Canciones", "Álbumes", "Artistas", "Favoritos", "Listas"]
                            delegate: Rectangle {
                                required property string modelData
                                required property int index
                                width: 92; height: 24; radius: 8
                                color: index === Math.min(4, Math.floor(m.seg / 0.64)) && m.escena === 0 ? "#40ffffff" : "transparent"
                                Label { x: 9; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData; color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold }
                            }
                        }
                    }
                    Grid {
                        x: 118; y: 20; columns: 4; columnSpacing: 12; rowSpacing: 10
                        Repeater {
                            model: 8
                            delegate: Column {
                                required property int index
                                readonly property real e: m.escena === 0 ? d.rebote((m.seg - 0.12 - index * 0.08) / 0.45) : 1
                                spacing: 5; scale: 0.4 + 0.6 * e; opacity: Math.max(0, Math.min(1, e))
                                Caratula { width: 68; height: 68; arriba: d.tonos[parent.index][0]; abajo: d.tonos[parent.index][1] }
                                Linea { width: 46; height: 5 }
                            }
                        }
                    }
                    Rectangle {
                        x: 118; y: 204; width: 316; height: 26; radius: 13; color: "#33ffffff"
                        Caratula { x: 4; y: 3; width: 20; height: 20 }
                        Trazo { x: 30; y: 1; camino: "M9 6 L18 12 L9 18 Z"; lleno: true }
                        Rectangle { x: 62; y: 11; width: 238; height: 4; radius: 2; color: "#40ffffff"
                            Rectangle { height: 4; radius: 2; color: "white"; width: parent.width * (0.2 + 0.6 * m.seg / m.dura) } }
                    }
                }
            }

            Escena {   // portada viva: el fondo toma los colores y la carátula respira
                num: 1
                Repeater {
                    model: ["#fa2d55", "#6a3df0", "#f97316"]
                    delegate: Rectangle {
                        required property string modelData
                        required property int index
                        width: 210; height: 210; radius: 105; color: modelData; opacity: 0.42
                        x: 150 + 130 * Math.cos(d.t * 0.7 + index * 2.1)
                        y: 40 + 60 * Math.sin(d.t * 0.9 + index * 2.1)
                    }
                }
                Caratula {
                    x: 66; y: 48; width: 180; height: 180
                    scale: 1 + 0.045 * Math.sin(d.t * 3)
                    rotation: 1.6 * Math.sin(d.t * 1.4)
                }
                Linea { x: 278; y: 82; width: 150; height: 14 }
                Linea { x: 278; y: 106; width: 96; opacity: 0.55 }
                Repeater {
                    model: 9
                    delegate: Rectangle {
                        required property int index
                        x: 278 + index * 19; width: 9; radius: 4.5; color: "white"; opacity: 0.92
                        height: 12 + 50 * Math.abs(Math.sin(d.t * (2.3 + index % 3 * 0.6) + index * 0.9))
                        y: 176 - height
                    }
                }
                Rectangle { x: 278; y: 192; width: 170; height: 5; radius: 2.5; color: "#40ffffff"
                    Rectangle { height: 5; radius: 2.5; color: "white"; width: parent.width * (0.15 + 0.7 * m.seg / m.dura) } }
                Row {
                    x: 312; y: 212; spacing: 22
                    Trazo { camino: "M19 6 L11 12 L19 18 Z M7 6 V18"; lleno: true }
                    Trazo { camino: "M8 5 V19 M16 5 V19"; scale: 1.2 }
                    Trazo { camino: "M5 6 L13 12 L5 18 Z M17 6 V18"; lleno: true }
                }
            }

            Escena {   // la caja se abre como un libro y el disco sale girando
                num: 2
                Rectangle { x: 120; y: 236; width: 280; height: 22; radius: 11; color: "#40000000" }
                Item {
                    id: estuche
                    x: 128; y: 40; width: 190; height: 190
                    readonly property real abre: m.escena === 2 ? d.suave((m.seg - 0.55) / 0.8) : 0
                    transform: Rotation { origin.x: 95; origin.y: 95; axis { x: 0; y: 1; z: 0 }
                        angle: 16 * Math.sin(d.t * 1.3) * (1 - estuche.abre * 0.7) }
                    Rectangle { anchors.fill: parent; radius: 10; color: "#26ffffff"; border.color: "#80ffffff" }
                    Rectangle {   // el disco
                        x: 18 + 108 * (m.escena === 2 ? d.suave((m.seg - 1.15) / 0.8) : 0); y: 14
                        width: 162; height: 162; radius: 81; color: "#dfe4f0"; rotation: d.t * 150
                        Repeater { model: ["#9fd8ff", "#ffc2e2", "#c9ffd6"]
                            delegate: Rectangle { required property string modelData; required property int index
                                anchors.centerIn: parent; width: 14; height: 150; radius: 7; rotation: index * 60; color: modelData; opacity: 0.7 } }
                        Rectangle { anchors.centerIn: parent; width: 58; height: 58; radius: 29; color: "#fa2d55" }
                        Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: "#3a0817" }
                    }
                    Item {   // la tapa, con bisagra a la izquierda
                        anchors.fill: parent
                        transform: Rotation { origin.x: 0; origin.y: 95; axis { x: 0; y: 1; z: 0 } angle: -118 * estuche.abre }
                        Caratula { anchors.fill: parent; radius: 10; opacity: 1 - 0.45 * estuche.abre }
                        Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.color: "#b3ffffff"; border.width: 2 }
                        Rectangle { width: 12; height: parent.height; radius: 6; color: "#59ffffff" }
                        Rectangle { x: 40 + 110 * d.ciclo(2.6); y: 0; width: 22; height: parent.height; color: "white"; opacity: 0.14 }
                    }
                }
            }

            Escena {   // favoritos que se marcan y la cola que entra por un lado
                num: 3
                Column {
                    x: 40; y: 34; spacing: 8
                    Repeater {
                        model: 5
                        delegate: Rectangle {
                            id: fila
                            required property int index
                            readonly property real e: m.escena === 3 ? d.rebote((m.seg - index * 0.09) / 0.45) : 1
                            readonly property bool fav: m.escena === 3 && m.seg > 0.7 + index * 0.3 && index % 2 === 0
                            width: 260; height: 38; radius: 12; color: "#26ffffff"
                            opacity: Math.max(0, Math.min(1, e)); transform: Translate { x: -40 * (1 - Math.min(1, fila.e)) }
                            Caratula { x: 6; y: 5; width: 28; height: 28; arriba: d.tonos[fila.index][0]; abajo: d.tonos[fila.index][1] }
                            Linea { x: 44; y: 10; width: 90 + 14 * (fila.index % 3); height: 7 }
                            Linea { x: 44; y: 23; width: 56; height: 5; opacity: 0.5 }
                            Trazo {
                                x: 228; y: 7; camino: d.corazon; lleno: fila.fav; tinta: fila.fav ? "#ff5c7c" : "#99ffffff"
                                scale: fila.fav ? 1.12 : 0.85
                                Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 4 } }
                            }
                        }
                    }
                }
                Rectangle {
                    x: 318 + 210 * (1 - (m.escena === 3 ? d.suave((m.seg - 0.9) / 0.6) : 1)); y: 34; width: 164; height: 222; radius: 18
                    color: "#4d000000"; border.color: "#33ffffff"
                    Label { x: 14; y: 12; text: "A continuación"; color: "white"; font.pixelSize: 13; font.weight: Font.Bold }
                    Column {
                        x: 12; y: 40; spacing: 9
                        Repeater { model: 4
                            delegate: Row { required property int index; spacing: 8
                                Caratula { width: 34; height: 34; arriba: d.tonos[index + 4][0]; abajo: d.tonos[index + 4][1] }
                                Column { anchors.verticalCenter: parent.verticalCenter; spacing: 5
                                    Linea { width: 82; height: 6 }
                                    Linea { width: 50; height: 5; opacity: 0.5 } } } }
                    }
                }
            }

            Escena {   // los mismos controles, en la isla
                num: 4
                Rectangle {
                    id: isla
                    readonly property real e: m.escena === 4 ? d.rebote((m.seg - 0.25) / 0.6) : 1
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 66; width: 150 + 270 * e; height: 36 + 100 * e; radius: 18 + 24 * e; color: "#0b0b0f"; border.color: "#33ffffff"
                    clip: true
                    Item {
                        anchors.centerIn: parent; width: 420; height: 136
                        opacity: Math.max(0, Math.min(1, (isla.e - 0.5) * 2))
                        Caratula { x: 20; y: 20; width: 64; height: 64 }
                        Linea { x: 98; y: 34; width: 150; height: 11 }
                        Linea { x: 98; y: 56; width: 90; opacity: 0.5 }
                        Repeater { model: 5
                            delegate: Rectangle { required property int index
                                x: 338 + index * 12; width: 6; radius: 3; color: "#ff5c7c"
                                height: 8 + 28 * Math.abs(Math.sin(d.t * (2.6 + index % 2) + index)); y: 52 - height / 2 } }
                        Rectangle { x: 20; y: 108; width: 240; height: 5; radius: 2.5; color: "#33ffffff"
                            Rectangle { height: 5; radius: 2.5; color: "white"; width: parent.width * (0.3 + 0.5 * m.seg / m.dura) } }
                        Row {
                            x: 284; y: 98; spacing: 20
                            Trazo { camino: "M19 6 L11 12 L19 18 Z M7 6 V18"; lleno: true }
                            Trazo { camino: "M8 5 V19 M16 5 V19" }
                            Trazo { camino: "M5 6 L13 12 L5 18 Z M17 6 V18"; lleno: true }
                        }
                    }
                }
            }

            Rectangle {   // qué se está enseñando
                anchors.horizontalCenter: parent.horizontalCenter
                y: 276; height: 30; radius: 15; color: "#40000000"
                width: rotulo.implicitWidth + 32
                Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                Label { id: rotulo; anchors.centerIn: parent; text: m.nombres[m.escena]; color: "white"; font.pixelSize: 13; font.weight: Font.Bold }
            }
        }
    }
    Component {   // una ventana que se abre y se cierra con rebote
        id: ventanas
        Item {
            Rectangle {
                x: 60 - 14 * Math.sin(d.t * 0.9); y: 90 + 8 * Math.sin(d.t * 0.9)
                width: 250; height: 170; radius: 20; color: "#1affffff"; border.color: "#2effffff"
            }
            Rectangle {
                id: win
                readonly property real c: d.ciclo(3.6)
                readonly property real e: c < 0.2 ? d.rebote(c / 0.2) : c < 0.78 ? 1 : 1 - d.suave((c - 0.78) / 0.18)
                x: 170; y: 50; width: 290; height: 220; radius: 22; color: "#eeedff"
                scale: 0.7 + 0.3 * e; opacity: Math.max(0, Math.min(1, e * 1.4))
                transform: Translate { y: 40 * (1 - Math.min(1, win.e)) }
                Row {
                    x: 16; y: 16; spacing: 8
                    Repeater { model: ["#ff5f57", "#febc2e", "#28c840"]
                        delegate: Rectangle { required property string modelData; width: 12; height: 12; radius: 6; color: modelData } }
                }
            }
        }
    }
    Component {   // rayo que late y suelta ondas
        id: rayo
        Item {
            Repeater {
                model: 3
                delegate: Rectangle {
                    required property int index
                    readonly property real c: d.ciclo(2.4, index * 0.8)
                    anchors.centerIn: parent; width: 190; height: 190; radius: 95
                    color: "transparent"; border.width: 3; border.color: "#b3ffffff"
                    scale: 0.55 + 1.2 * c; opacity: 0.8 * (1 - c)
                }
            }
            Shape {
                anchors.centerIn: parent; width: 120; height: 160
                preferredRendererType: Shape.CurveRenderer
                scale: 1 + 0.13 * Math.max(0, Math.sin(d.t * 3.5))
                ShapePath {
                    fillColor: "white"; strokeColor: "transparent"
                    PathSvg { path: "M70 0 L4 94 H52 L42 160 L116 62 H66 Z" }
                }
            }
        }
    }
    Component {   // HEIC viaja hacia JPG
        id: convertir
        Item {
            readonly property real c: d.ciclo(3)
            readonly property real va: c < 0.25 ? 0 : c < 0.55 ? d.suave((c - 0.25) / 0.3) : 1 - d.suave((c - 0.55) / 0.45)
            Rectangle {
                x: 70 + 34 * parent.va; y: 100; width: 130; height: 120; radius: 22; color: "#29ffffff"
                opacity: 1 - 0.75 * parent.va; scale: 1 - 0.18 * parent.va
                Label { anchors.centerIn: parent; text: "HEIC"; color: "white"; font.pixelSize: 30; font.weight: Font.ExtraBold }
            }
            Shape {
                x: 232 + 10 * Math.abs(Math.sin(d.t * 3)); y: 132; width: 56; height: 56
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "white"; strokeWidth: 5; fillColor: "transparent"
                    capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                    PathSvg { path: "M8 28 H44 M30 14 L44 28 L30 42" }
                }
            }
            Rectangle {
                x: 320; y: 100; width: 130; height: 120; radius: 22; color: "#ffd27f"
                scale: 1 + 0.14 * Math.sin(Math.PI * d.suave((parent.c - 0.4) / 0.32))
                Label { anchors.centerIn: parent; text: "JPG"; color: "#3a2300"; font.pixelSize: 30; font.weight: Font.ExtraBold }
            }
        }
    }
    Component {   // una nota que flota y se escribe
        id: notas
        Item {
            Rectangle {
                x: 170; y: 56 - 14 * (0.5 + 0.5 * Math.sin(d.t * 2)); width: 180; height: 210; radius: 20
                color: "#ffd60a"; rotation: -5
                Repeater {
                    model: 4
                    delegate: Rectangle {
                        required property int index
                        x: 24; y: 36 + index * 30; height: 10; radius: 5; color: "#7a6400"
                        width: (index === 3 ? 90 : 132) * d.suave(d.ciclo(3.2, index * 0.35) / 0.4)
                    }
                }
            }
        }
    }
    Component {   // la flecha de restaurar gira
        id: respaldo
        Item {
            Rectangle {
                anchors.centerIn: parent; width: 190; height: 190; radius: 44; color: "#30d158"
                anchors.verticalCenterOffset: -7 * Math.sin(d.t * 2)
                Shape {
                    anchors.centerIn: parent; width: 96; height: 96
                    preferredRendererType: Shape.CurveRenderer
                    rotation: -360 * d.suave((d.ciclo(3.2) - 0.2) / 0.5)
                    ShapePath {
                        strokeColor: "#06310f"; strokeWidth: 8; fillColor: "transparent"
                        capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                        PathSvg { path: "M12 48 A36 36 0 1 0 24 21 M12 16 V36 H32" }
                    }
                }
            }
        }
    }
    Component {
        id: generico
        Item {
            Label { anchors.centerIn: parent; text: "✦"; color: "white"; font.pixelSize: 120; scale: 1 + 0.1 * Math.sin(d.t * 2.5); rotation: 8 * Math.sin(d.t) }
        }
    }
}
