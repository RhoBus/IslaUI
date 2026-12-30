// El asistente nace de la píldora: ella misma se transforma en una tarjeta de vidrio líquido,
// brilla mientras escucha y vuelve a ser píldora al cerrarse. Con música, una gota la acompaña al lado.
import QtQuick

Item {
    id: bubble
    property bool open: false
    property string mode: "idle"            // idle (escribir) | listening | thinking | answer | key
    property string message: ""
    property string draft: field.text
    property bool glassy: true
    property color tint: "#14141a"          // el mismo cristal que la píldora y el reproductor
    property real maxAnswer: 320
    signal ask(string text)
    property string askai: ""
    signal askAI()
    signal addKey(string provider)
    signal getKey(string provider)
    signal dismiss()

    function focusField() { field.forceActiveFocus() }
    function clear() { field.text = "" }

    readonly property bool listening: mode === "listening"
    readonly property bool thinking: mode === "thinking"
    // la píldora, en coordenadas de la pantalla: de ahí nace la tarjeta y ahí vuelve
    property rect pill: Qt.rect((width - 150) / 2, -34, 150, 32)
    readonly property bool covering: open || mh > 0.14
    // ---- música en curso ----
    property bool media: false
    property bool playing: false
    property real progress: 0
    property string art: ""
    signal mediaToggle()

    readonly property real wantW: listening ? 340 : thinking ? 280 : 540
    readonly property real wantH: listening ? 200 : thinking ? 128
                                  : mode === "key" ? 250 : mode === "answer" ? 150 + Math.min(maxAnswer, answer.implicitHeight) + (askai !== "" ? 44 : 0) : 164

    // el ancho va un poco por delante del alto, como el reproductor de la píldora
    property real mw: open ? 1 : 0
    Behavior on mw { NumberAnimation { duration: bubble.open ? 480 : 380; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] } }
    property real mh: open ? 1 : 0
    Behavior on mh { NumberAnimation { duration: bubble.open ? 600 : 420; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] } }
    property real cardW: wantW
    Behavior on cardW { NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] } }
    property real cardH: wantH
    Behavior on cardH { NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] } }
    function clamp(x) { return Math.max(0, Math.min(1, x)) }

    property real phase: 0
    NumberAnimation on phase {
        running: bubble.visible && bubble.open
        from: 0; to: Math.PI * 2; loops: Animation.Infinite
        duration: bubble.thinking ? 1100 : bubble.listening ? 1700 : 5200
    }
    property real energy: listening ? 1 : thinking ? 0.6 : 0.22
    Behavior on energy { NumberAnimation { duration: 450 } }
    onPhaseChanged: wave.requestPaint()

    // ---- la gota de la música: se desprende de la tarjeta hacia la derecha ----
    Item {
        id: drop
        readonly property real out: bubble.clamp((bubble.mh - 0.35) / 0.65)
        visible: bubble.media && out > 0.01
        width: 54; height: 54
        x: Math.min(bubble.width - width - 6, body.x + body.width - width + (width + 12) * out)
        y: body.y
        scale: 0.5 + 0.5 * out
        Rectangle {
            property bool isGlass: true
            anchors.fill: parent
            radius: width / 2
            color: Qt.alpha(bubble.tint, bubble.glassy ? 0.30 : 0.95)
            LiquidRim { radius: parent.radius; k: 1.3 }
        }
        Image { id: cover; visible: false; asynchronous: true; source: bubble.art; sourceSize.width: 128
                onStatusChanged: if (status === Image.Ready) { if (disc.isImageLoaded(source)) disc.requestPaint(); else disc.loadImage(source) } }
        Canvas {
            id: disc
            anchors.fill: parent
            onImageLoaded: requestPaint()
            property real at: bubble.progress
            onAtChanged: requestPaint()
            onVisibleChanged: requestPaint()
            onPaint: {
                var g = getContext("2d"), c = width / 2
                g.reset()
                if (cover.status === Image.Ready && isImageLoaded(cover.source)) {
                    g.save(); g.beginPath(); g.arc(c, c, c - 8, 0, Math.PI * 2); g.clip()
                    g.drawImage(cover.source, 8, 8, width - 16, height - 16)
                    g.fillStyle = "rgba(0,0,0,0.35)"; g.fillRect(0, 0, width, height); g.restore()
                }
                g.lineWidth = 3; g.lineCap = "round"
                g.strokeStyle = "rgba(255,255,255,0.22)"; g.beginPath(); g.arc(c, c, c - 4, 0, Math.PI * 2); g.stroke()
                if (at > 0) { g.strokeStyle = "#ffffff"; g.beginPath(); g.arc(c, c, c - 4, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * at); g.stroke() }
            }
        }
        // pausa mientras suena; triángulo cuando está detenida
        Row {
            anchors.centerIn: parent; spacing: 4; visible: bubble.playing
            Repeater { model: 2; Rectangle { width: 4; height: 14; radius: 2; color: "white" } }
        }
        Text { anchors.centerIn: parent; anchors.horizontalCenterOffset: 1; visible: !bubble.playing; text: "\u25B6\uFE0E"; color: "white"; font.pixelSize: 15 }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bubble.mediaToggle() }
    }

    Rectangle {
        id: body
        property bool isGlass: true
        readonly property real openY: Math.max(8, bubble.pill.y)
        width: Math.max(bubble.pill.height, bubble.pill.width + (bubble.cardW - bubble.pill.width) * bubble.mw)
        height: Math.max(bubble.pill.height * 0.9, bubble.pill.height + (bubble.cardH - bubble.pill.height) * bubble.mh)
        x: Math.round(Math.max(8, Math.min(bubble.width - width - 8, bubble.pill.x + bubble.pill.width / 2 - width / 2)))
        y: bubble.pill.y + (openY - bubble.pill.y) * bubble.clamp(bubble.mh * 2)
        readonly property real cardRadius: bubble.listening || bubble.thinking ? Math.min(height / 2, 64) : 40
        radius: Math.min(height / 2, width / 2, bubble.pill.height / 2 + (cardRadius - bubble.pill.height / 2) * bubble.clamp(bubble.mh))
        opacity: bubble.open ? 1 : bubble.clamp(bubble.mh / 0.14)
        visible: bubble.open || bubble.mh > 0.01
        clip: true
        // vidrio líquido: deja ver lo de atrás, desenfocado
        color: Qt.alpha(bubble.tint, bubble.glassy ? 0.30 : 0.95)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12)
        LiquidRimVivo { radius: body.radius; z: 5 }

        MouseArea { anchors.fill: parent }

        Item {
        id: content
        width: bubble.cardW; height: bubble.cardH
        anchors.horizontalCenter: parent.horizontalCenter
        opacity: bubble.clamp((bubble.mh - 0.45) / 0.45)
        scale: 0.92 + 0.08 * bubble.clamp(bubble.mh)
        transformOrigin: Item.Top

        // la banda de luz
        Canvas {
            id: wave
            x: 0
            y: bubble.listening ? parent.height * 0.16 : bubble.thinking ? parent.height * 0.04 : -22
            width: parent.width; height: bubble.listening ? 104 : bubble.thinking ? 80 : 72
            Behavior on y { NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] } }
            // cresta de luz blanca con los colores de IslaUI: rosa a violeta por encima, turquesa a azul por debajo
            onPaint: {
                var g = getContext("2d"), w = width, h = height, e = bubble.energy, t = bubble.phase
                g.reset()
                g.globalCompositeOperation = "lighter"
                g.lineCap = "round"
                var mid = 0.5 + 0.07 * Math.sin(t)
                function crest(x, lift) {
                    var u = x / w, bell = Math.exp(-Math.pow((u - mid) / 0.24, 2))
                    return h * 0.64 - h * (0.16 + 0.14 * e) * bell * lift + h * 0.05 * e * Math.sin(u * 9 + t * 2)
                }
                function band(stops, offset, lift, size, alpha) {
                    var grad = g.createLinearGradient(w * 0.04, 0, w * 0.96, 0)
                    for (var i = 0; i < stops.length; i++) grad.addColorStop(stops[i][0], stops[i][1])
                    g.strokeStyle = grad
                    // varios trazos, cada vez más finos, hacen de desenfoque
                    for (var k = 5; k >= 1; k--) {
                        g.globalAlpha = alpha / k
                        g.lineWidth = Math.max(1, size * k / 2.6)
                        g.beginPath()
                        for (var x = w * 0.05; x <= w * 0.95; x += w / 40) {
                            var y = crest(x, lift) + offset
                            if (x === w * 0.05) g.moveTo(x, y); else g.lineTo(x, y)
                        }
                        g.stroke()
                    }
                }
                var d = h * (0.07 + 0.04 * e)
                band([[0, "rgba(255,95,192,0)"], [0.3, "#ff8ad4"], [0.5, "#ff5fc0"], [0.72, "#b14cf0"], [0.88, "#6f45ff"], [1, "rgba(91,47,214,0)"]], -d * 0.7, 1.15, d, 0.8)
                band([[0, "rgba(94,231,255,0)"], [0.24, "#5ee7ff"], [0.48, "#38bcff"], [0.68, "#2f7bff"], [0.86, "#6a4dff"], [1, "rgba(91,47,214,0)"]], d * 0.9, 0.7, d * 1.5, 0.8)
                band([[0, "rgba(255,255,255,0)"], [0.3, "rgba(255,255,255,0.7)"], [0.5, "#ffffff"], [0.72, "rgba(255,255,255,0.6)"], [1, "rgba(255,255,255,0)"]], 0, 1, h * 0.028, 0.95)
            }
        }

        Text {
            visible: bubble.listening || bubble.thinking
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: bubble.listening ? 34 : 18
            text: bubble.listening ? "Te escucho…" : "Pensando…"
            color: "#e6ffffff"; font.pixelSize: bubble.listening ? 22 : 15; font.weight: Font.DemiBold
            SequentialAnimation on opacity {
                running: visible; loops: Animation.Infinite
                NumberAnimation { to: 0.55; duration: 700 }
                NumberAnimation { to: 1; duration: 700 }
            }
        }
        // respuesta, escritura y clave
        Item {
            anchors.fill: parent
            visible: opacity > 0
            opacity: bubble.open && !bubble.listening && !bubble.thinking ? 1 : 0
            // al volver a escuchar desaparece enseguida, para no encimarse con «Te escucho…»
            Behavior on opacity { NumberAnimation { duration: bubble.listening || bubble.thinking ? 40 : 220 } }

            Flickable {
                x: 30; y: 48; width: parent.width - 60
                height: parent.height - 48 - (bubble.mode === "key" ? 98 : bubble.askai !== "" ? 120 : 76)
                contentHeight: answer.implicitHeight; clip: true
                boundsBehavior: Flickable.StopAtBounds
                Text {
                    id: answer
                    width: parent.width
                    text: bubble.message !== "" ? bubble.message
                          : bubble.mode === "key" ? "Para preguntas libres necesito una clave de API de ChatGPT (o de Gemini). Se guarda solo en este equipo."
                          : "¿En qué te ayudo?"
                    textFormat: Text.PlainText
                    color: "white"; font.pixelSize: 17; lineHeight: 1.15
                    wrapMode: Text.Wrap
                    horizontalAlignment: implicitHeight < 30 ? Text.AlignHCenter : Text.AlignLeft
                }
            }

            Rectangle {
                visible: bubble.mode === "answer" && bubble.askai !== ""
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 74
                width: 190; height: 34; radius: 17
                color: aiPress.containsMouse ? "#3a9bff" : "#0a84ff"
                Text { anchors.centerIn: parent; text: "\u2726  Preguntar a la IA"; color: "white"; font.pixelSize: 13; font.weight: Font.DemiBold }
                MouseArea { id: aiPress; anchors.fill: parent; hoverEnabled: true; onClicked: bubble.askAI() }
            }
            Column {
                visible: bubble.mode === "key"
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 14
                spacing: 8
                Row {
                    spacing: 12
                    Repeater {
                        model: [["Pegar clave ChatGPT", "chatgpt"], ["Pegar clave Gemini", "gemini"]]
                        Rectangle {
                            required property var modelData
                            width: 190; height: 40; radius: 20
                            color: press.containsMouse ? "#3a9bff" : "#0a84ff"
                            Text { anchors.centerIn: parent; text: parent.modelData[0]; color: "white"; font.pixelSize: 14; font.weight: Font.DemiBold }
                            MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: bubble.addKey(parent.modelData[1]) }
                        }
                    }
                }
                Row {
                    spacing: 12
                    Repeater {
                        model: [["Conseguir en OpenAI", "chatgpt"], ["Conseguir en Google", "gemini"]]
                        Text {
                            required property var modelData
                            width: 190; horizontalAlignment: Text.AlignHCenter
                            text: modelData[0]; color: "#b0ffffff"; font.pixelSize: 12; font.underline: true
                            MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: bubble.getKey(parent.modelData[1]) }
                        }
                    }
                }
            }

            Rectangle {
                visible: bubble.mode !== "key"
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
                height: 46; radius: 23
                color: Qt.rgba(1, 1, 1, 0.12); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.14)
                Rectangle {
                    id: beta
                    anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                    width: 46; height: 22; radius: 11; color: Qt.rgba(1, 1, 1, 0.14)
                    Text { anchors.centerIn: parent; text: "BETA"; color: "#d0ffffff"; font.pixelSize: 10; font.weight: Font.Bold }
                }
                TextInput {
                    id: field
                    anchors { left: parent.left; leftMargin: 20; right: beta.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    color: "white"; font.pixelSize: 15; clip: true
                    selectionColor: "#0a84ff"
                    Keys.onEscapePressed: bubble.dismiss()
                    Keys.onReturnPressed: if (text.trim() !== "") bubble.ask(text.trim())
                    Keys.onEnterPressed: if (text.trim() !== "") bubble.ask(text.trim())
                    Text { visible: field.text === ""; text: "Escribe tu pregunta"; color: "#80ffffff"; font.pixelSize: 15 }
                }
            }
        }
        }
    }
}
