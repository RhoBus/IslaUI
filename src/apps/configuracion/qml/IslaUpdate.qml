import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Shapes
import QtQuick.Window
import Cristal
import CristalBackend

// Actualizaciones de IslaUI: una esfera de cristal líquido con la versión dentro. Al buscar giran dos
// cometas y salen ondas; al instalar, un anillo marca el avance; al terminar, palomita y confeti.
// La actualización se hace aquí mismo, en segundo plano: no se abre el instalador.
Column {
    id: u
    spacing: 16

    readonly property string script: Backend.homePath() + "/.local/share/plasma/plasmoids/org.local.dynamicisland/contents/scripts/ajustes.py"
    property var o: ({})
    property string estado: "reposo"      // reposo | buscando | alDia | nueva | descargando | instalando | listo | error
    property string aviso: ""
    property string pagina: ""
    property var respuesta: null
    property bool minimo: false           // la animación dura al menos un momento
    property int pedido: -1
    readonly property bool buscando: estado === "buscando" || estado === "descargando"
    property int bajada: -1
    property int paso: 0
    property int total: 0
    property string detalle: ""
    property var avisos: []
    property bool hayNovedades: false
    property real arrastre: 0             // el anillo avanza poco a poco dentro de cada paso
    readonly property real progreso: estado === "listo" ? 1 : total > 0 ? Math.min(0.98, (Math.max(0, paso - 1) + arrastre) / total) : 0.02
    readonly property bool trabajando: buscando || estado === "instalando"

    function parse(salida) {
        var l = salida.split("\n").filter(t => t.charAt(0) === "{")
        try { return JSON.parse(l[l.length - 1]) } catch (e) { return null }
    }
    function comprobar() {
        if (trabajando) return
        var r = repo.text.trim()
        aviso = ""; pagina = ""; respuesta = null; minimo = false; estado = "buscando"
        // primero se guarda el repositorio escrito y luego se consulta
        if (r !== (o.repo || "")) { var g = parse(Backend.run("python3", [script, "set", "repo", r])); if (g) o = g }
        pedido = Backend.runAsync("python3", [script, "actualizar"])
        espera.restart()
    }
    function instalar() {
        if (trabajando) return
        paso = 0; total = 0; arrastre = 0; avisos = []
        estado = "descargando"
        bajada = Backend.runAsync("python3", [script, "instalar"])
    }
    function terminar() {
        if (!minimo || respuesta === null) return
        var r = respuesta
        aviso = r.aviso || "No se pudo comprobar."
        pagina = r.pagina || ""
        estado = pagina !== "" ? "nueva" : aviso.indexOf("última") >= 0 ? "alDia" : "error"
        onda.restart(); salto.restart()
        if (estado === "alDia") palomita.restart()
    }
    function seguir() {
        var a = parse(Backend.run("python3", [script, "avance"]))
        if (!a) return                    // mientras se copia IslaUI el guion no está un momento
        if (a.estado === "instalando") {
            if (a.paso !== paso) arrastre = 0
            paso = a.paso || 0; total = a.total || 0; detalle = a.texto || ""
            arrastre = Math.min(0.92, arrastre + (0.92 - arrastre) * 0.035)
            return
        }
        avisos = a.avisos || []
        if (a.estado === "listo") {
            hayNovedades = !!a.novedades
            aviso = "Ya tienes IslaUI " + a.version
            estado = "listo"
            var g = parse(Backend.run("python3", [script, "get"])); if (g) o = g
            onda.restart(); salto.restart(); palomita.restart(); confeti.restart()
            if (hayNovedades) relevo.restart()
        } else {
            aviso = a.texto || "No se pudo actualizar."
            estado = "error"
            onda.restart()
        }
    }
    Timer { interval: 600; repeat: true; running: u.estado === "instalando"; onTriggered: u.seguir() }
    // con novedades se abre la Configuración recién instalada, que da la bienvenida
    Timer {
        id: relevo; interval: 2200
        onTriggered: {
            if (Backend.launch(Backend.homePath() + "/.local/bin/cristal-settings", ["islaupdate"]))
                u.Window.window.dismiss()
        }
    }
    Timer { id: espera; interval: 2800; onTriggered: { u.minimo = true; u.terminar() } }
    Connections {
        target: Backend
        function onProcessFinished(id, code, salida) {
            if (id === u.bajada) {
                var b = u.parse(salida) || ({})
                if (b.actualizando) { u.estado = "instalando"; u.detalle = "Preparando…"; return }
                u.aviso = b.aviso || "No se pudo descargar la actualización."
                u.estado = "error"
                return
            }
            if (id !== u.pedido) return
            var r = u.parse(salida)
            if (r) u.o = r
            u.respuesta = r || ({})
            u.terminar()
        }
    }
    Component.onCompleted: {
        o = parse(Backend.run("python3", [script, "get"])) || ({})
        var a = parse(Backend.run("python3", [script, "avance"]))     // ¿seguía una en marcha?
        if (a && a.estado === "instalando") { estado = "instalando"; seguir(); return }
        var p = parse(Backend.run("python3", [script, "pendiente"]))   // si vienes del aviso, ya está a la vista
        if (p && p.pagina) { aviso = p.aviso; pagina = p.pagina; estado = "nueva" }
        else if (o.repo) Qt.callLater(comprobar)     // al abrir la página busca sola
    }

    // ---------- la esfera ----------
    Item {
        id: orbe
        width: parent.width; height: 340

        property real t: 0
        property real ritmo: u.trabajando ? 1 : 0
        Behavior on ritmo { NumberAnimation { duration: 900; easing.type: Easing.InOutCubic } }
        property real reloj: 0            // avanza más deprisa mientras trabaja
        FrameAnimation {
            running: orbe.visible && orbe.Window.visibility !== Window.Minimized
            onTriggered: {
                var dt = Math.min(frameTime, 0.05)
                orbe.t += dt
                orbe.reloj += dt * (0.55 + 1.9 * orbe.ritmo)
            }
        }
        readonly property bool bien: u.estado === "alDia" || u.estado === "listo"
        property color tono1: bien ? "#35e0a1" : u.estado === "error" ? "#ffb340" : "#35d6ff"
        property color tono2: bien ? "#14a8c8" : u.estado === "error" ? "#ff5f6d" : "#6a5cff"
        property color tono3: bien ? "#9dff7a" : u.estado === "error" ? "#ff8a3d" : "#ff62b8"
        Behavior on tono1 { ColorAnimation { duration: 700 } }
        Behavior on tono2 { ColorAnimation { duration: 700 } }
        Behavior on tono3 { ColorAnimation { duration: 700 } }
        function con(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

        Item {
            id: centro
            anchors.centerIn: parent
            width: 300; height: 300

            // aura que respira
            Shape {
                anchors.centerIn: parent; width: 380; height: 380
                scale: 1 + 0.05 * Math.sin(orbe.t * 1.6)
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: RadialGradient {
                        centerX: 190; centerY: 190; centerRadius: 190; focalX: 190; focalY: 190
                        GradientStop { position: 0.30; color: orbe.con(orbe.tono2, 0.34 + 0.12 * orbe.ritmo) }
                        GradientStop { position: 0.62; color: orbe.con(orbe.tono1, 0.12) }
                        GradientStop { position: 1.00; color: orbe.con(orbe.tono1, 0) }
                    }
                    PathAngleArc { centerX: 190; centerY: 190; radiusX: 190; radiusY: 190; startAngle: 0; sweepAngle: 360 }
                }
            }

            // ondas que salen mientras busca
            Repeater {
                model: 4
                delegate: Rectangle {
                    required property int index
                    readonly property real f: (orbe.reloj * 0.34 + index / 4) % 1
                    anchors.centerIn: parent
                    width: 180 + 190 * f; height: width; radius: width / 2
                    color: "transparent"
                    border.width: 1.6; border.color: index % 2 ? orbe.tono3 : orbe.tono1
                    opacity: orbe.ritmo * 0.5 * (1 - f) * Math.min(1, f * 5)
                }
            }

            // motas que viajan hacia el centro al descargar e instalar
            Repeater {
                model: 26
                delegate: Item {
                    id: mota
                    required property int index
                    readonly property real f: (orbe.reloj * (0.22 + (index % 5) * 0.035) + index * 0.618) % 1
                    anchors.fill: parent
                    rotation: index * 137.5 + f * 70
                    visible: opacity > 0
                    opacity: u.estado === "descargando" || u.estado === "instalando" ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 500 } }
                    Rectangle {
                        width: (3 + mota.index % 3) * (1 - mota.f * 0.5); height: width; radius: width / 2
                        x: 150 + 205 - 100 * mota.f * mota.f; y: 150
                        color: [orbe.tono1, orbe.tono3, "white"][mota.index % 3]
                        opacity: Math.sin(Math.PI * mota.f)
                    }
                }
            }

            // la esfera: tres manchas de color que se mueven por dentro, brillo y filo
            Item {
                id: esfera
                anchors.centerIn: parent
                width: 196; height: 196
                scale: 1 + 0.025 * Math.sin(orbe.t * 2.1) + 0.02 * orbe.ritmo * Math.sin(orbe.reloj * 3)
                Rectangle { anchors.fill: parent; radius: width / 2; color: Qt.darker(orbe.tono2, 2.6) }
                Repeater {
                    model: 3
                    delegate: Shape {
                        id: liquido
                        required property int index
                        readonly property color tinta: [orbe.tono1, orbe.tono2, orbe.tono3][index]
                        readonly property real cx: 98 + 62 * Math.sin(orbe.reloj * (0.9 + index * 0.23) + index * 2.1)
                        readonly property real cy: 98 + 62 * Math.cos(orbe.reloj * (0.7 + index * 0.31) + index * 4.0)
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: "transparent"
                            fillGradient: RadialGradient {
                                centerX: liquido.cx; centerY: liquido.cy; focalX: centerX; focalY: centerY; centerRadius: 118
                                GradientStop { position: 0.0; color: orbe.con(liquido.tinta, 0.95) }
                                GradientStop { position: 0.55; color: orbe.con(liquido.tinta, 0.35) }
                                GradientStop { position: 1.0; color: orbe.con(liquido.tinta, 0) }
                            }
                            PathAngleArc { centerX: 98; centerY: 98; radiusX: 98; radiusY: 98; startAngle: 0; sweepAngle: 360 }
                        }
                    }
                }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {   // sombra del borde: da volumen
                        strokeColor: "transparent"
                        fillGradient: RadialGradient {
                            centerX: 98; centerY: 90; focalX: centerX; focalY: centerY; centerRadius: 112
                            GradientStop { position: 0.6; color: "#00000000" }
                            GradientStop { position: 1.0; color: "#66000000" }
                        }
                        PathAngleArc { centerX: 98; centerY: 98; radiusX: 98; radiusY: 98; startAngle: 0; sweepAngle: 360 }
                    }
                    ShapePath {   // reflejo de arriba
                        strokeColor: "transparent"
                        fillGradient: LinearGradient {
                            x1: 0; y1: 8; x2: 0; y2: 86
                            GradientStop { position: 0.0; color: "#8cffffff" }
                            GradientStop { position: 1.0; color: "#00ffffff" }
                        }
                        PathAngleArc { centerX: 98; centerY: 48; radiusX: 64; radiusY: 39; startAngle: 0; sweepAngle: 360 }
                    }
                }
                Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border.width: 1.2; border.color: "#66ffffff" }
            }

            // dos cometas en sentidos contrarios
            Repeater {
                model: [ { r: 116, v: 190, c: 0, o: 0 }, { r: 130, v: -135, c: 2, o: 170 } ]
                delegate: Item {
                    id: cometa
                    required property var modelData
                    anchors.fill: parent
                    rotation: orbe.reloj * modelData.v * 0.55 + modelData.o
                    opacity: u.estado === "instalando" ? 0 : 0.18 + 0.82 * orbe.ritmo
                    Behavior on opacity { NumberAnimation { duration: 500 } }
                    Repeater {
                        model: 26
                        delegate: Rectangle {
                            required property int index
                            readonly property real a: -(index * 0.052) * (cometa.modelData.v > 0 ? 1 : -1)
                            width: 7 * (1 - index / 30); height: width; radius: width / 2
                            x: 150 + cometa.modelData.r * Math.cos(a) - width / 2
                            y: 150 + cometa.modelData.r * Math.sin(a) - height / 2
                            color: index === 0 ? "white" : cometa.modelData.c === 0 ? orbe.tono1 : orbe.tono3
                            opacity: Math.pow(1 - index / 26, 1.6)
                        }
                    }
                }
            }

            // anillo de avance
            Shape {
                id: anillo
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                opacity: u.estado === "instalando" || u.estado === "listo" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 400 } }
                property real v: u.progreso
                Behavior on v { NumberAnimation { duration: 650; easing.type: Easing.OutCubic } }
                ShapePath {
                    strokeColor: Theme.ctl; strokeWidth: 9; fillColor: "transparent"
                    PathAngleArc { centerX: 150; centerY: 150; radiusX: 122; radiusY: 122; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    strokeColor: orbe.tono1; strokeWidth: 9; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 150; centerY: 150; radiusX: 122; radiusY: 122; startAngle: -90; sweepAngle: 360 * anillo.v }
                }
            }
            Rectangle {   // punta luminosa del anillo
                readonly property real a: (anillo.v * 360 - 90) * Math.PI / 180
                width: 17; height: 17; radius: 8.5; color: "white"
                x: 150 + 122 * Math.cos(a) - 8.5; y: 150 + 122 * Math.sin(a) - 8.5
                visible: u.estado === "instalando"
                Rectangle { anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: orbe.tono1
                            opacity: 0.25 + 0.15 * Math.sin(orbe.t * 5); z: -1 }
            }

            // onda al terminar
            Rectangle {
                id: aro
                anchors.centerIn: parent
                width: 196; height: width; radius: width / 2
                color: "transparent"; border.width: 3; border.color: orbe.tono1
                opacity: 0
                ParallelAnimation {
                    id: onda
                    NumberAnimation { target: aro; property: "scale"; from: 0.9; to: 1.9; duration: 1000; easing.type: Easing.OutCubic }
                    NumberAnimation { target: aro; property: "opacity"; from: 0.9; to: 0; duration: 1000; easing.type: Easing.OutCubic }
                }
            }

            // confeti al actualizar
            Item {
                id: fiesta
                anchors.fill: parent
                property real f: 0
                NumberAnimation { id: confeti; target: fiesta; property: "f"; from: 0; to: 1; duration: 1700; easing.type: Easing.OutCubic }
                visible: f > 0 && f < 1
                Repeater {
                    model: 44
                    delegate: Rectangle {
                        required property int index
                        readonly property real a: index * 2.39996
                        readonly property real d: 90 + (index * 53) % 140
                        width: 5 + index % 4; height: width * 2.2; radius: width / 2
                        x: 150 + Math.cos(a) * d * fiesta.f * 1.25
                        y: 150 + Math.sin(a) * d * fiesta.f + 110 * fiesta.f * fiesta.f
                        rotation: index * 40 + fiesta.f * 420 * (index % 2 ? 1 : -1)
                        color: ["#35d6ff", "#a98bff", "#ff62b8", "#ffd166", "#35e0a1"][index % 5]
                        opacity: 1 - Math.pow(fiesta.f, 3)
                    }
                }
            }

            // dentro de la esfera
            Item {
                anchors.centerIn: parent
                width: 196; height: 196
                NumberAnimation on scale { id: salto; from: 0.7; to: 1; duration: 560; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
                Column {
                    anchors.centerIn: parent
                    opacity: orbe.bien ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 250 } }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; color: "#d9ffffff"; font.pixelSize: 14; font.weight: Font.DemiBold
                            text: u.estado === "instalando" ? "Instalando" : u.estado === "nueva" ? "Nueva versión" : "IslaUI" }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; color: "white"; font.pixelSize: 50; font.weight: Font.Light
                            text: u.estado === "instalando" ? Math.round(anillo.v * 100) + "%"
                                : u.estado === "nueva" ? (u.aviso.match(/\d+(\.\d+)*\s*$/) || [u.o.version || "—"])[0]     // la que se ofrece
                                : u.o.version || "—" }
                }
                // palomita que se dibuja sola
                Shape {
                    id: marca
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    visible: orbe.bien
                    property real f: 0
                    NumberAnimation { id: palomita; target: marca; property: "f"; from: 0; to: 1; duration: 650; easing.type: Easing.InOutCubic }
                    ShapePath {
                        strokeColor: "white"; strokeWidth: 13; fillColor: "transparent"
                        capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                        startX: 60; startY: 101
                        PathLine { x: 60 + 26 * Math.min(1, marca.f / 0.38); y: 101 + 25 * Math.min(1, marca.f / 0.38) }
                        PathLine { x: 60 + 26 * Math.min(1, marca.f / 0.38) + 52 * Math.max(0, (marca.f - 0.38) / 0.62)
                                   y: 101 + 25 * Math.min(1, marca.f / 0.38) - 52 * Math.max(0, (marca.f - 0.38) / 0.62) }
                    }
                }
            }
        }
    }

    Label {
        width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        color: Theme.text; font.pixelSize: 19; font.weight: Font.DemiBold
        text: u.estado === "descargando" ? "Descargando la actualización…" : u.estado === "instalando" ? "Actualizando IslaUI…"
            : u.buscando ? "Buscando actualizaciones…" : u.estado === "reposo" ? "Actualizaciones de IslaUI" : u.aviso
    }
    Label {
        width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        color: Theme.sub; font.pixelSize: 13
        visible: text !== ""
        text: u.estado === "instalando" ? u.detalle + "\nLa barra se reiniciará un momento al terminar."
            : u.estado === "listo" ? u.avisos.concat(u.hayNovedades ? ["Abriendo las novedades…"] : []).join("\n") : ""
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        GButton {
            primary: u.estado !== "nueva"; enabled: !u.buscando; visible: u.estado !== "instalando" && u.estado !== "listo"
            text: u.estado === "reposo" || u.buscando ? "Buscar actualizaciones" : "Volver a buscar"
            onClicked: u.comprobar()
        }
        GButton { visible: u.estado === "nueva"; primary: true; text: "Descargar e instalar"; onClicked: u.instalar() }
        GButton { visible: u.estado === "error" && u.pagina !== ""; text: "Abrir la página"; onClicked: Qt.openUrlExternally(u.pagina) }
    }
    Card {
        width: parent.width
        TextRow {
            width: parent.width; first: true
            label: "Repositorio en GitHub"; sub: "Donde se publican las versiones."
            TextField {
                id: repo
                width: 230; text: u.o.repo || ""; placeholderText: "usuario/IslaUI"
                color: Theme.text; placeholderTextColor: Theme.sub
                background: Rectangle { radius: height / 2; color: Theme.ctl; border.color: repo.activeFocus ? Theme.accent : Theme.line }
                leftPadding: 12
                onAccepted: u.comprobar()
            }
        }
        TextRow {
            width: parent.width
            label: "Avisarme de versiones nuevas"; sub: "Una notificación cuando llegue. Consulta GitHub cada 30 minutos."
            GSwitch {
                checked: u.o.avisos !== false
                onToggled: { var g = u.parse(Backend.run("python3", [u.script, "set", "avisos", checked ? "1" : "0"])); if (g) u.o = g }
            }
        }
    }
}
