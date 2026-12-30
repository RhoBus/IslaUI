// Lo nuevo de IslaUI, en ilustraciones que van pasando mientras se instala
import QtQuick

Item {
    id: car
    property int actual: 0
    property bool activo: true
    property var novedades: []
    readonly property color tinta: "#f4f4f6"
    readonly property color suave: "#b4b4bc"
    function ir(n) { actual = (n + novedades.length) % novedades.length; reloj.restart() }
    Timer { id: reloj; interval: 6000; repeat: true; running: car.activo; onTriggered: car.actual = (car.actual + 1) % car.novedades.length }

    component Vidrio: Rectangle {
        color: Qt.rgba(1, 1, 1, 0.14); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.30); radius: 16
    }
    component Linea: Rectangle { height: 7; radius: 3.5; color: Qt.rgba(1, 1, 1, 0.45) }
    component Interruptor: Rectangle {
        width: 34; height: 20; radius: 10; color: "#30d158"
        Rectangle { x: 16; y: 2; width: 16; height: 16; radius: 8; color: "white" }
    }
    component Semaforo: Row {
        spacing: 6
        Repeater {
            model: ["#ff5f57", "#febc2e", "#28c840"]
            Rectangle { required property string modelData; width: 11; height: 11; radius: 5.5; color: modelData }
        }
    }

    // escenario
    Rectangle {
        id: escena
        width: parent.width; height: 270; radius: 22; clip: true
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.14)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#12355f" }
            GradientStop { position: 0.55; color: "#34286a" }
            GradientStop { position: 1; color: "#5c2350" }
        }

        Repeater {
            model: car.novedades.length
            Item {
                id: hoja
                required property int index
                readonly property bool visto: car.actual === index
                anchors.fill: parent
                opacity: visto ? 1 : 0
                visible: opacity > 0.01
                scale: visto ? 1 : 1.06
                Behavior on opacity { NumberAnimation { duration: 450 } }
                Behavior on scale { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                Loader {
                    anchors.fill: parent
                    sourceComponent: [isla, centro, dock, spotlight, drop, widgets, escenario, asistente, cristal, apps, extras, identidad][hoja.index]
                }
            }
        }
    }

    // 1 · la isla se abre y se cierra con la música
    Component {
        id: isla
        Item {
            onVisibleChanged: if (visible) { pildora.abierta = 0; abrir.restart() }
            Rectangle {
                id: pildora
                property real abierta: 0
                anchors.horizontalCenter: parent.horizontalCenter; y: 34
                width: 150 + 250 * abierta; height: 36 + 84 * abierta; radius: 18 + 16 * abierta
                color: "#e6101014"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22)
                SequentialAnimation on abierta {
                    id: abrir
                    PauseAnimation { duration: 700 }
                    NumberAnimation { to: 1; duration: 650; easing.type: Easing.OutBack }
                    PauseAnimation { duration: 3000 }
                    NumberAnimation { to: 0; duration: 420; easing.type: Easing.InOutCubic }
                }
                Rectangle {
                    x: 8 + 10 * pildora.abierta; y: 8 + 10 * pildora.abierta
                    width: 20 + 64 * pildora.abierta; height: width; radius: width * 0.28
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#ff9f0a" }
                        GradientStop { position: 1; color: "#ff375f" }
                    }
                }
                Column {
                    x: 118; y: 34; spacing: 12; opacity: Math.max(0, pildora.abierta * 2 - 1)
                    Linea { width: 150; height: 9; color: "white" }
                    Linea { width: 100 }
                    Rectangle {
                        width: 250; height: 5; radius: 2.5; color: Qt.rgba(1, 1, 1, 0.2)
                        Rectangle { width: parent.width * 0.6; height: 5; radius: 2.5; color: "white" }
                    }
                }
                Row {
                    anchors.right: parent.right; anchors.rightMargin: 14; y: 10; spacing: 3; height: 16
                    Repeater {
                        model: 5
                        Rectangle {
                            id: barra
                            required property int index
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3; radius: 1.5; height: 6; color: "#64d2ff"
                            SequentialAnimation on height {
                                loops: Animation.Infinite
                                NumberAnimation { to: 16; duration: 260 + barra.index * 70 }
                                NumberAnimation { to: 4; duration: 320 + barra.index * 40 }
                            }
                        }
                    }
                }
            }
        }
    }

    // 2 · centro de control
    Component {
        id: centro
        Item {
            Row {
                anchors.centerIn: parent; spacing: 12
                Column {
                    spacing: 12
                    Repeater {
                        model: ["#0a84ff", "#0a84ff", "#bf5af2"]
                        Vidrio {
                            required property string modelData
                            width: 190; height: 62; radius: 31
                            Rectangle { x: 11; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: 20; color: modelData }
                            Column { x: 64; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                Linea { width: 90; color: "white" } Linea { width: 60 } }
                        }
                    }
                }
                Column {
                    spacing: 12
                    Repeater {
                        model: 3
                        Vidrio {
                            id: desliza
                            required property int index
                            width: 270; height: 62; radius: 22
                            Linea { x: 18; y: 13; width: 70; color: "white" }
                            Rectangle {
                                x: 18; y: 34; width: parent.width - 36; height: 12; radius: 6; color: Qt.rgba(1, 1, 1, 0.20)
                                Rectangle {
                                    height: 12; radius: 6; color: "white"; width: 60
                                    SequentialAnimation on width {
                                        loops: Animation.Infinite
                                        NumberAnimation { to: 200 - desliza.index * 34; duration: 1500; easing.type: Easing.InOutCubic }
                                        NumberAnimation { to: 70 + desliza.index * 40; duration: 1500; easing.type: Easing.InOutCubic }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // 3 · dock con ampliación y rebote
    Component {
        id: dock
        Item {
            id: d
            property real foco: 0
            onVisibleChanged: if (visible) { foco = 0; pasar.restart() }
            SequentialAnimation on foco {
                id: pasar
                NumberAnimation { to: 6; duration: 2300; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0; duration: 2300; easing.type: Easing.InOutSine }
            }
            Vidrio { anchors.horizontalCenter: parent.horizontalCenter; y: 160; width: 520; height: 76; radius: 26 }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; y: 100; height: 126; spacing: 12
                Repeater {
                    model: ["#0a84ff", "#30d158", "#ff9f0a", "#bf5af2", "#ff375f", "#64d2ff", "#8e8e93"]
                    Rectangle {
                        required property string modelData
                        required property int index
                        readonly property real cerca: Math.max(0, 1 - Math.abs(d.foco - index) / 1.8)
                        anchors.bottom: parent.bottom
                        width: 52 + 30 * cerca; height: width; radius: width * 0.27
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.lighter(modelData, 1.35) }
                            GradientStop { position: 1; color: modelData }
                        }
                        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.4)
                    }
                }
            }
        }
    }

    // 4 · Faro: aparece, se teclea y salen los resultados
    Component {
        id: spotlight
        Item {
            id: s
            property int paso: 0
            readonly property string escrito: "kon".substring(0, Math.max(0, Math.min(3, paso - 4)))
            readonly property bool buscando: escrito !== ""
            readonly property int elegido: paso < 10 ? 0 : (paso < 12 ? 1 : 2)
            onVisibleChanged: if (visible) paso = 0
            Timer { interval: 340; repeat: true; running: s.visible && car.activo; onTriggered: s.paso = Math.min(s.paso + 1, 13) }

            Vidrio {
                id: panel
                anchors.horizontalCenter: parent.horizontalCenter; y: 22
                width: 430; radius: 24; clip: true
                height: s.paso < 1 ? 54 : (s.buscando ? 196 : 226)
                opacity: s.paso < 14 ? 1 : 0
                scale: s.paso < 14 ? 1 : 0.94
                color: "#cc232328"
                Behavior on height { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 260 } }
                Behavior on scale { NumberAnimation { duration: 260 } }

                // lupa, texto y cursor
                Rectangle { x: 18; y: 18; width: 14; height: 14; radius: 7; color: "transparent"; border.width: 2; border.color: car.suave }
                Rectangle { x: 29; y: 31; width: 7; height: 2; radius: 1; rotation: 45; color: car.suave }
                Text {
                    id: texto
                    x: 48; y: 15; font.pixelSize: 18
                    text: s.buscando ? s.escrito : "Buscar"
                    color: s.buscando ? car.tinta : Qt.rgba(1, 1, 1, 0.35)
                }
                Rectangle {
                    x: s.buscando ? texto.x + texto.width + 2 : 46; y: 17; width: 2; height: 20; color: "#0a84ff"
                    visible: s.paso % 2 === 0
                }
                Rectangle { x: 16; y: 53; width: parent.width - 32; height: 1; color: Qt.rgba(1, 1, 1, 0.14) }

                // apps por categorías
                Column {
                    x: 24; y: 64; spacing: 8
                    opacity: s.buscando ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    Repeater {
                        model: [["Sugerencias", ["#0a84ff", "#ff9f0a", "#30d158", "#bf5af2", "#64d2ff"]],
                                ["Productividad", ["#ff375f", "#ffd60a", "#5e5ce6", "#30d158", "#ff9f0a"]]]
                        Column {
                            required property var modelData
                            spacing: 8
                            Text { text: modelData[0]; color: car.suave; font.pixelSize: 11; font.weight: Font.DemiBold }
                            Row {
                                spacing: 40
                                Repeater {
                                    model: modelData[1]
                                    Rectangle {
                                        required property string modelData
                                        width: 44; height: 44; radius: 12
                                        gradient: Gradient {
                                            GradientStop { position: 0; color: Qt.lighter(modelData, 1.35) }
                                            GradientStop { position: 1; color: modelData }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // resultados
                Item {
                    y: 62; width: parent.width; height: 126
                    opacity: s.buscando ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    Rectangle {
                        x: 10; y: s.elegido * 42; width: parent.width - 20; height: 40; radius: 13; color: "#0a84ff"
                        Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }
                    Repeater {
                        model: [["Konsole", "Terminal", "#3a3a3c"], ["Kontact", "Información personal", "#ff9f0a"], ["KolourPaint", "Programa de dibujo", "#30d158"]]
                        Item {
                            required property var modelData
                            required property int index
                            y: index * 42; width: parent.width; height: 40
                            Rectangle { x: 20; y: 6; width: 28; height: 28; radius: 8; color: modelData[2]; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3) }
                            Text { id: nom; x: 60; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: "white"; font.pixelSize: 14 }
                            Text { anchors.left: nom.right; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 11 }
                        }
                    }
                }
            }
        }
    }

    // IslaDrop: la píldora se abre con tus dispositivos, el archivo vuela al teléfono y llega
    Component {
        id: drop
        Item {
            id: dr
            property int paso: 0
            readonly property bool abierto: paso >= 1
            readonly property bool enviando: paso >= 4
            readonly property bool listo: paso >= 8
            onVisibleChanged: if (visible) paso = 0
            Timer { interval: 450; repeat: true; running: dr.visible && car.activo; onTriggered: dr.paso = Math.min(dr.paso + 1, 9) }

            Vidrio {
                id: hojaDrop
                anchors.horizontalCenter: parent.horizontalCenter; y: 22
                width: dr.abierto ? 440 : 160; height: dr.abierto ? 226 : 38
                radius: dr.abierto ? 30 : 19; color: "#cc232328"; clip: true
                Behavior on width { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
                Behavior on height { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
                Item {
                    width: 440; height: 226; anchors.horizontalCenter: parent.horizontalCenter
                    opacity: dr.abierto ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 250 } }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 16; text: "IslaDrop"; color: "white"; font.pixelSize: 16; font.weight: Font.Bold }

                    Repeater {
                        model: [["Teléfono", 110, 34, 58], ["Tableta", 250, 52, 66]]
                        Item {
                            id: ap
                            required property var modelData
                            required property int index
                            readonly property bool destino: index === 0
                            x: modelData[1]; y: 58; width: 80; height: 112
                            scale: destino && dr.paso === 3 ? 0.9 : 1
                            Behavior on scale { NumberAnimation { duration: 160 } }
                            Rectangle { x: 2; y: 0; width: 76; height: 76; radius: 38; color: Qt.rgba(1, 1, 1, 0.14) }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter; y: 38 - height / 2
                                width: ap.modelData[2] * 0.75; height: ap.modelData[3] * 0.75; radius: 7
                                color: "transparent"; border.width: 3; border.color: "white"
                            }
                            // el avance rodea al dispositivo
                            Canvas {
                                x: -2; y: -4; width: 84; height: 84
                                visible: ap.destino && dr.enviando
                                property real v: dr.listo ? 1 : (dr.enviando ? (dr.paso - 3) / 5 : 0)
                                Behavior on v { NumberAnimation { duration: 450 } }
                                onVChanged: requestPaint()
                                onPaint: {
                                    var c = getContext("2d"); c.reset()
                                    c.lineWidth = 4; c.lineCap = "round"; c.strokeStyle = dr.listo ? "#30d158" : "#0a84ff"
                                    c.beginPath(); c.arc(42, 42, 39, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * v); c.stroke()
                                }
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 86; text: ap.destino && dr.listo ? "Enviado" : ap.modelData[0]; color: ap.destino && dr.listo ? "#30d158" : car.suave; font.pixelSize: 12 }
                        }
                    }

                    // la foto: baja desde arriba y entra en el teléfono
                    Rectangle {
                        width: 44; height: 44; radius: 10
                        x: dr.enviando ? 128 : 30; y: dr.enviando ? 74 : 150
                        scale: dr.enviando ? 0.2 : 1
                        opacity: dr.paso >= 2 && dr.paso < 5 ? 1 : 0
                        gradient: Gradient { GradientStop { position: 0; color: "#64d2ff" } GradientStop { position: 1; color: "#bf5af2" } }
                        border.width: 2; border.color: "white"
                        Behavior on x { NumberAnimation { duration: 500; easing.type: Easing.InOutCubic } }
                        Behavior on y { NumberAnimation { duration: 500; easing.type: Easing.InBack } }
                        Behavior on scale { NumberAnimation { duration: 500; easing.type: Easing.InCubic } }
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                    }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 194; text: dr.listo ? "Listo, ya está en tu teléfono" : (dr.enviando ? "Enviando foto…" : "Elige a dónde enviarlo"); color: car.suave; font.pixelSize: 12 }
                }
            }
        }
    }

    // Widgets: van cayendo sobre el escritorio, uno tras otro
    Component {
        id: widgets
        Item {
            id: wg
            property int paso: 0
            onVisibleChanged: if (visible) paso = 0
            Timer { interval: 420; repeat: true; running: wg.visible && car.activo; onTriggered: wg.paso = Math.min(wg.paso + 1, 6) }
            component Ficha: Vidrio {
                property int turno: 0
                readonly property bool puesta: wg.paso > turno
                radius: 24
                opacity: puesta ? 1 : 0
                scale: puesta ? 1 : 0.6
                Behavior on opacity { NumberAnimation { duration: 220 } }
                Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
            }
            Item {
                anchors.centerIn: parent; width: 504; height: 226

                // reloj
                Ficha {
                    turno: 0; width: 108; height: 108
                    Rectangle {
                        anchors.centerIn: parent; width: 82; height: 82; radius: 41; color: "#f4f4f6"
                        Rectangle { x: 39.5; y: 19; width: 3; height: 24; radius: 1.5; color: "#232328"; transformOrigin: Item.Bottom; rotation: -55 }
                        Rectangle { x: 40; y: 11; width: 2; height: 32; radius: 1; color: "#232328"; transformOrigin: Item.Bottom; rotation: 60 }
                        Rectangle {
                            x: 40.5; y: 9; width: 1; height: 34; color: "#ff9f0a"; transformOrigin: Item.Bottom
                            NumberAnimation on rotation { from: 0; to: 360; duration: 6000; loops: Animation.Infinite; running: wg.visible }
                        }
                        Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: "#ff9f0a" }
                    }
                }
                // clima
                Ficha {
                    turno: 1; x: 120; width: 228; height: 108
                    color: Qt.rgba(0.20, 0.45, 0.80, 0.55)
                    Text { x: 16; y: 12; text: "Clima"; color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold }
                    Text { x: 16; y: 28; text: "22°"; color: "white"; font.pixelSize: 40; font.weight: Font.Light }
                    Text { x: 16; y: 82; text: "Despejado"; color: "#dce8ff"; font.pixelSize: 11 }
                    Rectangle { x: 156; y: 26; width: 48; height: 48; radius: 24; color: "#ffd60a" }
                }
                // batería
                Ficha {
                    turno: 2; x: 360; width: 144; height: 108
                    Canvas {
                        anchors.horizontalCenter: parent.horizontalCenter; y: 12; width: 66; height: 66
                        onPaint: {
                            var c = getContext("2d"); c.reset(); c.lineWidth = 7; c.lineCap = "round"
                            c.strokeStyle = "#55ffffff"; c.beginPath(); c.arc(33, 33, 28, 0, Math.PI * 2); c.stroke()
                            c.strokeStyle = "#30d158"; c.beginPath(); c.arc(33, 33, 28, -Math.PI / 2, Math.PI * 1.22); c.stroke()
                        }
                        Text { anchors.centerIn: parent; text: "86%"; color: "white"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 84; text: "Batería"; color: car.suave; font.pixelSize: 11 }
                }
                // música
                Ficha {
                    turno: 3; y: 120; width: 248; height: 106
                    color: Qt.rgba(0.70, 0.18, 0.30, 0.65)
                    Rectangle { x: 14; y: 16; width: 74; height: 74; radius: 14; gradient: Gradient { GradientStop { position: 0; color: "#ff9f0a" } GradientStop { position: 1; color: "#ff375f" } } }
                    Linea { x: 102; y: 28; width: 110; color: "white" }
                    Linea { x: 102; y: 46; width: 74 }
                    Row {
                        x: 102; y: 66; spacing: 4
                        Repeater {
                            model: 14
                            Item {
                                required property int index
                                width: 5; height: 24
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter; width: 3; radius: 1.5; height: 6; color: "white"
                                    SequentialAnimation on height {
                                        loops: Animation.Infinite; running: wg.visible
                                        NumberAnimation { to: 10 + (index * 7) % 14; duration: 260 + (index % 4) * 70 }
                                        NumberAnimation { to: 5; duration: 260 + (index % 3) * 80 }
                                    }
                                }
                            }
                        }
                    }
                }
                // foto
                Ficha {
                    turno: 4; x: 260; y: 120; width: 244; height: 106; clip: true
                    gradient: Gradient { GradientStop { position: 0; color: "#64d2ff" } GradientStop { position: 1; color: "#ff9f7a" } }
                    Rectangle { x: 30; y: 62; width: 130; height: 130; rotation: 45; color: "#2f6b5a" }
                    Rectangle { x: 120; y: 74; width: 110; height: 110; rotation: 45; color: "#245246" }
                    Rectangle { x: 180; y: 18; width: 26; height: 26; radius: 13; color: "#fff3b0" }
                }
            }
        }
    }

    // 5 · el mismo cristal en ventanas y menús
    // Panel esmerilado: dentro vuelve a pintar los círculos difuminados, y por eso se ven borrosos
    component Esmerilado: Item {
        id: e
        property var circulos: null
        property real radio: 24
        property real velo: 0.14
        Canvas {
            id: lienzo
            anchors.fill: parent
            onPaint: {
                var g = getContext("2d"), w = width, h = height, r = e.radio
                g.reset()
                g.beginPath()
                g.moveTo(r, 0); g.arcTo(w, 0, w, h, r); g.arcTo(w, h, 0, h, r); g.arcTo(0, h, 0, 0, r); g.arcTo(0, 0, w, 0, r)
                g.closePath(); g.clip()
                // el fondo del escenario, para tapar los círculos nítidos
                var f = g.createLinearGradient(-e.x, 0, -e.x + e.parent.width, 0)
                f.addColorStop(0, "#12355f"); f.addColorStop(0.55, "#34286a"); f.addColorStop(1, "#5c2350")
                g.fillStyle = f; g.fillRect(0, 0, w, h)
                for (var i = 0; e.circulos && i < e.circulos.count; i++) {
                    var c = e.circulos.itemAt(i)
                    if (!c) continue
                    var cx = c.x + c.width / 2 - e.x, cy = c.y + c.height / 2 - e.y
                    var d = g.createRadialGradient(cx, cy, 0, cx, cy, c.width)
                    var t = String(c.color), base = "rgba(" + parseInt(t.substr(1, 2), 16) + "," + parseInt(t.substr(3, 2), 16) + "," + parseInt(t.substr(5, 2), 16) + ","
                    d.addColorStop(0, base + "0.85)"); d.addColorStop(0.3, base + "0.70)")
                    d.addColorStop(0.62, base + "0.25)"); d.addColorStop(1, base + "0)")
                    g.fillStyle = d; g.fillRect(cx - c.width, cy - c.width, c.width * 2, c.width * 2)
                }
                g.fillStyle = Qt.rgba(1, 1, 1, e.velo); g.fillRect(0, 0, w, h)
            }
        }
        Timer { interval: 33; repeat: true; running: e.visible && car.activo; onTriggered: lienzo.requestPaint() }
        Rectangle { anchors.fill: parent; radius: e.radio; color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.34) }
    }
    Component {
        id: cristal
        Item {
            Repeater {
                id: bolas
                model: [["#0a84ff", 190, 60], ["#ff375f", 520, 130], ["#30d158", 330, 170]]
                Rectangle {
                    required property var modelData
                    x: modelData[1]; y: modelData[2]; width: 110; height: 110; radius: 55; color: modelData[0]
                    SequentialAnimation on x {
                        loops: Animation.Infinite
                        NumberAnimation { to: modelData[1] + 90; duration: 2600; easing.type: Easing.InOutSine }
                        NumberAnimation { to: modelData[1]; duration: 2600; easing.type: Easing.InOutSine }
                    }
                }
            }
            Esmerilado {
                circulos: bolas
                x: 230; y: 40; width: 320; height: 190
                Semaforo { x: 16; y: 16 }
                Column { x: 24; y: 56; spacing: 18
                    Repeater { model: [220, 180, 250, 150]; Linea { required property int modelData; width: modelData } } }
            }
            Esmerilado {
                circulos: bolas; radio: 18; velo: 0.20
                x: 500; y: 96; width: 170; height: 140
                Rectangle { x: 8; y: 44; width: 154; height: 28; radius: 10; color: "#0a84ff" }
                Column { x: 20; y: 20; spacing: 24
                    Repeater { model: 4; Linea { width: 100; color: "white" } } }
            }
        }
    }

    // 6 · aplicaciones a juego
    Component {
        id: apps
        Item {
            Rectangle {
                anchors.centerIn: parent; width: 560; height: 210; radius: 22
                color: "#d91e1e1e"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22)
                Vidrio { x: 10; y: 10; width: 150; height: 190
                    Semaforo { x: 14; y: 14 }
                    Column { x: 16; y: 48; spacing: 20
                        Repeater { model: 5; Row { spacing: 10
                            Rectangle { width: 12; height: 9; radius: 3; y: -1; color: "#64d2ff" }
                            Linea { width: 76 } } } }
                }
                Grid {
                    x: 184; y: 24; columns: 4; columnSpacing: 30; rowSpacing: 16
                    Repeater {
                        model: 8
                        Item {
                            width: 62; height: 62
                            Rectangle { y: 6; width: 26; height: 14; radius: 6; x: 4; color: "#3f9cff" }
                            Rectangle { y: 13; x: 4; width: 54; height: 38; radius: 10
                                gradient: Gradient {
                                    GradientStop { position: 0; color: "#8fcaff" }
                                    GradientStop { position: 1; color: "#2f86ee" }
                                } }
                        }
                    }
                }
                Row { x: 184; y: 172; spacing: 14
                    Interruptor {}
                    Rectangle { width: 92; height: 24; radius: 12; y: -2; color: "#0a84ff" }
                    Rectangle { width: 92; height: 24; radius: 12; y: -2; color: Qt.rgba(1, 1, 1, 0.16) }
                }
            }
        }
    }

    // 7 · identidad: la pantalla de arranque en miniatura
    Component {
        id: identidad
        Item {
            Column {
                anchors.centerIn: parent; spacing: -10
                Image { source: "islaui.svg"; sourceSize: Qt.size(220, 220); width: 108; height: 108; anchors.horizontalCenter: parent.horizontalCenter }
                Image { source: "nombre.png"; width: implicitWidth * 0.22; height: implicitHeight * 0.22; mipmap: true; anchors.horizontalCenter: parent.horizontalCenter }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 48; verticalAlignment: Text.AlignVCenter
                    text: motor.version !== "" ? "Versión " + motor.version : ""
                    color: "#e8f0ff"; font.pixelSize: 17; font.weight: Font.Medium
                    style: Text.Raised; styleColor: "#40000000"
                }
            }
        }
    }

    // 8 · el asistente: se escribe la pregunta y llega la respuesta
    Component {
        id: asistente
        Item {
            id: as_
            property int paso: 0
            readonly property string pregunta: "¿Qué hora es?"
            onVisibleChanged: if (visible) paso = 0
            Timer { interval: 200; repeat: true; running: as_.visible && car.activo; onTriggered: as_.paso = Math.min(as_.paso + 1, 20) }
            Vidrio {
                anchors.horizontalCenter: parent.horizontalCenter; y: 34
                width: 430; height: 196; radius: 34; color: "#cc232328"
                // la misma onda del asistente, con los colores de IslaUI
                Canvas {
                    id: onda
                    x: 0; y: 38; width: parent.width; height: 44
                    property real t: 0
                    onTChanged: requestPaint()
                    NumberAnimation on t { from: 0; to: Math.PI * 2; duration: 3200; loops: Animation.Infinite; running: as_.visible && car.activo }
                    onPaint: {
                        var g = getContext("2d"), w = width, h = height
                        g.reset()
                        g.globalCompositeOperation = "lighter"
                        g.lineCap = "round"
                        function band(stops, offset, lift, size) {
                            var grad = g.createLinearGradient(w * 0.04, 0, w * 0.96, 0)
                            for (var i = 0; i < stops.length; i++) grad.addColorStop(stops[i][0], stops[i][1])
                            g.strokeStyle = grad
                            for (var k = 5; k >= 1; k--) {
                                g.globalAlpha = 0.85 / k
                                g.lineWidth = Math.max(1, size * k / 2.6)
                                g.beginPath()
                                for (var j = 0; j <= 36; j++) {
                                    var x = w * (0.05 + j * 0.025), u = x / w
                                    var bell = Math.exp(-Math.pow((u - 0.5 - 0.07 * Math.sin(t)) / 0.24, 2))
                                    var y = h * 0.66 - h * 0.34 * bell * lift + h * 0.05 * Math.sin(u * 9 + t * 2) + offset
                                    if (j === 0) g.moveTo(x, y); else g.lineTo(x, y)
                                }
                                g.stroke()
                            }
                        }
                        band([[0, "rgba(255,95,192,0)"], [0.3, "#ff8ad4"], [0.5, "#ff5fc0"], [0.72, "#b14cf0"], [0.88, "#6f45ff"], [1, "rgba(91,47,214,0)"]], -h * 0.07, 1.15, h * 0.1)
                        band([[0, "rgba(94,231,255,0)"], [0.24, "#5ee7ff"], [0.48, "#38bcff"], [0.68, "#2f7bff"], [0.86, "#6a4dff"], [1, "rgba(91,47,214,0)"]], h * 0.09, 0.7, h * 0.15)
                        band([[0, "rgba(255,255,255,0)"], [0.5, "#ffffff"], [1, "rgba(255,255,255,0)"]], 0, 1, h * 0.04)
                    }
                }
                Vidrio {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 16; width: 52; height: 22; radius: 11
                    Text { anchors.centerIn: parent; text: "BETA"; color: car.tinta; font.pixelSize: 10; font.weight: Font.Bold }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 94; color: "white"; font.pixelSize: 19
                    text: as_.paso > 17 ? "Son las nueve y media." : "¿En qué te ayudo?"
                }
                Vidrio {
                    x: 16; y: 136; width: parent.width - 32; height: 44; radius: 22
                    Text {
                        x: 20; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 15
                        readonly property bool vacio: as_.paso < 2 || as_.paso > 17
                        text: vacio ? "Escribe tu pregunta" : as_.pregunta.substring(0, as_.paso - 1)
                        color: vacio ? Qt.rgba(1, 1, 1, 0.45) : "white"
                    }
                }
            }
        }
    }

    // IslaStage: primero enseña cómo activarlo desde el Centro de control y luego lo muestra
    Component {
        id: escenario
        Item {
            id: st
            // décimas de segundo desde que entra la diapositiva (dura 6 s)
            property int t: 0
            onVisibleChanged: if (visible) t = 0
            Timer { interval: 88; repeat: true; running: st.visible && car.activo; onTriggered: st.t = Math.min(st.t + 1, 52) }
            readonly property bool abierto: t >= 9 && t < 29      // el Centro de control
            readonly property bool encendido: t >= 23
            readonly property int activa: t >= 45 ? 1 : 0
            readonly property real x0: (width - 600) / 2

            // barra superior con el icono del Centro de control
            Rectangle {
                width: parent.width; height: 26; color: "#30000000"
                Rectangle {
                    x: st.x0 + 566; y: 3; width: 26; height: 20; radius: 8
                    color: st.abierto ? "#50ffffff" : "transparent"
                    Column {
                        anchors.centerIn: parent; spacing: 3
                        Repeater { model: 2
                            Rectangle { required property int index; width: 14; height: 5; radius: 2.5; color: "white"
                                Rectangle { x: index ? 9 : 1; y: 1; width: 3; height: 3; radius: 1.5; color: "#303040" } } }
                    }
                }
            }

            // ventanas: amontonadas antes de encenderlo; después, una al centro y las demás a un lado
            Repeater {
                model: ["#0a84ff", "#30d158", "#ff9f0a", "#bf5af2"]
                Rectangle {
                    id: v
                    required property string modelData
                    required property int index
                    readonly property bool listo: st.t >= 30
                    readonly property bool centro: st.activa === index
                    readonly property int puesto: index - (index > st.activa ? 1 : 0)
                    x: st.x0 + (!listo ? 70 + index * 62 : (centro ? 200 : 14))
                    y: !listo ? 44 + index * 22 : (centro ? 46 : 48 + puesto * 68)
                    width: !listo ? 250 : (centro ? 330 : 88)
                    height: !listo ? 150 : (centro ? 188 : 54)
                    radius: listo && !centro ? 9 : 16
                    z: listo && centro ? 1 : 0
                    color: "#f5232328"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.30)
                    transform: Rotation {
                        origin.x: v.width / 2; origin.y: v.height / 2; axis { x: 0; y: 1; z: 0 }
                        angle: v.listo && !v.centro ? 24 : 0
                        Behavior on angle { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                    }
                    Behavior on x { enabled: st.t > 1; NumberAnimation { duration: 500; easing.type: Easing.InOutCubic } }
                    Behavior on y { enabled: st.t > 1; NumberAnimation { duration: 500; easing.type: Easing.InOutCubic } }
                    Behavior on width { enabled: st.t > 1; NumberAnimation { duration: 500; easing.type: Easing.InOutCubic } }
                    Behavior on height { enabled: st.t > 1; NumberAnimation { duration: 500; easing.type: Easing.InOutCubic } }
                    Rectangle { x: parent.width * 0.07; y: parent.height * 0.16; width: parent.width * 0.86; height: parent.height * 0.22; radius: height * 0.3; color: v.modelData }
                    Column {
                        x: parent.width * 0.07; y: parent.height * 0.5; spacing: parent.height * 0.08
                        Repeater { model: 3; Linea { required property int index; width: v.width * (0.7 - index * 0.14); height: Math.max(2, v.height * 0.035) } }
                    }
                }
            }

            // Centro de control con el icono de IslaStage
            Rectangle {
                id: panel
                x: st.x0 + 378; y: 32; z: 3; width: 214; height: 168; radius: 22
                color: "#f2303040"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
                opacity: st.abierto ? 1 : 0
                scale: st.abierto ? 1 : 0.7
                transformOrigin: Item.TopRight
                Behavior on opacity { NumberAnimation { duration: 240 } }
                Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                Vidrio { x: 10; y: 10; width: 94; height: 44; radius: 22; Rectangle { x: 6; y: 6; width: 32; height: 32; radius: 16; color: "#0a84ff" } Linea { x: 46; y: 18; width: 36; color: "white" } }
                Vidrio { x: 110; y: 10; width: 94; height: 44; radius: 22; Rectangle { x: 6; y: 6; width: 32; height: 32; radius: 16; color: "#0a84ff" } Linea { x: 46; y: 18; width: 36; color: "white" } }
                // el icono que hay que tocar
                Rectangle {
                    x: 10; y: 64; width: 44; height: 44; radius: 22
                    color: st.encendido ? "#f4f4f6" : "#38ffffff"
                    scale: st.t >= 22 && st.t < 24 ? 0.86 : 1
                    Behavior on color { ColorAnimation { duration: 220 } }
                    Behavior on scale { NumberAnimation { duration: 120 } }
                    Rectangle { x: 18; y: 14; width: 16; height: 16; radius: 3; color: st.encendido ? "#0a84ff" : "white" }
                    Repeater { model: 3; Rectangle { required property int index; x: 10; y: 15 + index * 6; width: 5; height: 2; radius: 1; color: st.encendido ? "#0a84ff" : "white" } }
                    Rectangle {
                        anchors.centerIn: parent; width: 56; height: 56; radius: 28; color: "transparent"; border.width: 2; border.color: "#ffd60a"
                        visible: st.t >= 13 && st.t < 29
                        SequentialAnimation on opacity { loops: Animation.Infinite; NumberAnimation { to: 0.25; duration: 350 } NumberAnimation { to: 1; duration: 350 } }
                    }
                }
                Repeater { model: 3; Vidrio { required property int index; x: 62 + index * 48; y: 66; width: 40; height: 40; radius: 20 } }
                Repeater { model: 2; Vidrio { required property int index; x: 10; y: 116 + index * 24; width: 194; height: 18; radius: 9; Rectangle { width: 120 - parent.index * 40; height: 18; radius: 9; color: "#ccffffff" } } }
            }

            // el puntero va al icono de la barra y luego al de IslaStage
            Item {
                z: 5
                x: st.x0 + (st.t < 3 ? 440 : (st.t < 13 ? 578 : 410))
                y: st.t < 3 ? 150 : (st.t < 13 ? 13 : 118)
                opacity: st.t < 29 ? 1 : 0
                Behavior on x { enabled: st.t > 1; NumberAnimation { duration: 600; easing.type: Easing.InOutCubic } }
                Behavior on y { enabled: st.t > 1; NumberAnimation { duration: 600; easing.type: Easing.InOutCubic } }
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Rectangle {
                    readonly property bool clic: (st.t >= 9 && st.t < 11) || (st.t >= 22 && st.t < 25)
                    x: -width / 2; y: -height / 2; width: clic ? 34 : 20; height: width; radius: width / 2
                    color: clic ? "#66ffffff" : "#e6ffffff"; border.width: 2; border.color: "#80000000"
                    Behavior on width { NumberAnimation { duration: 120 } }
                }
            }

            // el paso que se está mostrando
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                z: 6; height: 26; radius: 13; width: paso.implicitWidth + 28
                color: "#e6101014"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.25)
                Text {
                    id: paso
                    anchors.centerIn: parent; color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold
                    text: st.t < 13 ? "1 · Abre el Centro de control" : (st.t < 30 ? "2 · Toca el icono de IslaStage" : "Listo: tu app al centro, las demás a un lado")
                }
            }
        }
    }

    // lo demás: seis piezas que se van iluminando, cada una con cómo se usa
    Component {
        id: extras
        Item {
            id: ex
            property int i: 0
            onVisibleChanged: if (visible) i = 0
            Timer { interval: 800; repeat: true; running: ex.visible && car.activo; onTriggered: ex.i = Math.min(ex.i + 1, 5) }
            Grid {
                anchors.centerIn: parent; columns: 3; spacing: 12
                Repeater {
                    model: [["#ff9f0a", "Temporizadores", "Faro: «timer 10»"],
                            ["#30d158", "Fotos de Isla", "Tus fotos y videos"],
                            ["#0a84ff", "Portapapeles", "El botón junto a buscar"],
                            ["#bf5af2", "Capturas", "Miniatura flotante"],
                            ["#64d2ff", "Editor", "Anota tus capturas"],
                            ["#ff375f", "Esquinas activas", "Elígelas en Ajustes"]]
                    Vidrio {
                        id: pieza
                        required property var modelData
                        required property int index
                        readonly property bool activa: ex.i === index
                        width: 190; height: 96; radius: 22
                        scale: activa ? 1.06 : 1
                        opacity: activa ? 1 : 0.6
                        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                        Behavior on opacity { NumberAnimation { duration: 250 } }
                        Rectangle { x: 16; y: 16; width: 26; height: 26; radius: 13; color: pieza.modelData[0] }
                        Text { x: 16; y: 50; text: pieza.modelData[1]; color: "white"; font.pixelSize: 14; font.weight: Font.DemiBold }
                        Text { x: 16; y: 70; text: pieza.modelData[2]; color: "#c8c8d4"; font.pixelSize: 11 }
                    }
                }
            }
        }
    }

    // texto y puntos
    Column {
        anchors.top: escena.bottom; anchors.topMargin: 14; width: parent.width; spacing: 6
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
            Text {
                color: car.tinta; font.pixelSize: 20; font.weight: Font.Bold
                text: car.novedades.length ? car.novedades[car.actual][1] : ""
            }
            Rectangle {
                visible: car.novedades.length > 0 && car.novedades[car.actual][3] === true
                anchors.verticalCenter: parent.verticalCenter
                width: 50; height: 20; radius: 10; color: "#0a84ff"
                Text { anchors.centerIn: parent; text: "Nuevo"; color: "white"; font.pixelSize: 11; font.weight: Font.DemiBold }
            }
        }
        Text {
            width: 620; height: 36; anchors.horizontalCenter: parent.horizontalCenter
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: car.suave; font.pixelSize: 13
            text: car.novedades.length ? car.novedades[car.actual][2] : ""
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 7
            Repeater {
                model: car.novedades.length
                Rectangle {
                    required property int index
                    width: car.actual === index ? 22 : 8; height: 8; radius: 4
                    color: car.actual === index ? "white" : Qt.rgba(1, 1, 1, 0.28)
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: car.ir(index) }
                }
            }
        }
    }
}
