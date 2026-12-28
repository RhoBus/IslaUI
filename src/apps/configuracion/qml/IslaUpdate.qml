import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Shapes
import QtQuick.Window
import Cristal
import CristalBackend

// Actualizaciones de IslaUI: un cuadro de luz rodea la versión, entre nubes de color. Al trabajar se enciende y corren destellos; al terminar, fogonazo, palomita y confeti.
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
    property real desdePaso: 0            // cuándo empezó el paso (ms)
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
        paso = 0; total = 0; arrastre = 0; desdePaso = 0; avisos = []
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
            if (a.paso !== paso || desdePaso === 0) { arrastre = 0; desdePaso = Date.now() }
            paso = a.paso || 0; total = a.total || 0; detalle = a.texto || ""
            // no se sabe cuánto tarda compilar: avanza cada vez más despacio pero sin llegar a clavarse
            var s = (Date.now() - desdePaso) / 1000
            arrastre = 0.96 * s / (s + 50)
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

    // ---------- el centro ----------
    Item {
        id: orbe
        width: parent.width; height: 310

        property real t: 0
        property real ritmo: u.trabajando ? 1 : 0
        Behavior on ritmo { NumberAnimation { duration: 900; easing.type: Easing.InOutCubic } }
        property real reloj: 0            // avanza más deprisa mientras trabaja
        property real destello: 0         // fogonazo al cambiar de estado
        NumberAnimation { id: onda; target: orbe; property: "destello"; from: 0.6; to: 0; duration: 1100; easing.type: Easing.OutCubic }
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
        QtObject {
            id: anillo                     // avance suavizado
            property real v: u.progreso
            Behavior on v { NumberAnimation { duration: 650; easing.type: Easing.OutCubic } }
        }

        // tres nubes de color que flotan detrás
        Repeater {
            model: 3
            delegate: Shape {
                id: nube
                required property int index
                readonly property color tinta: [orbe.tono1, orbe.tono2, orbe.tono3][index]
                width: 300; height: 300
                x: orbe.width / 2 - 150 + 85 * Math.sin(orbe.reloj * (0.7 + index * 0.19) + index * 2.1)
                y: 0 + 26 * Math.cos(orbe.reloj * (0.9 + index * 0.23) + index * 4.0)
                scale: 1 + 0.14 * Math.sin(orbe.reloj * 1.3 + index * 2)
                opacity: 0.55 + 0.35 * orbe.ritmo
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: RadialGradient {
                        centerX: 150; centerY: 150; focalX: 150; focalY: 150; centerRadius: 150
                        GradientStop { position: 0.0; color: orbe.con(nube.tinta, 0.42) }
                        GradientStop { position: 0.5; color: orbe.con(nube.tinta, 0.14) }
                        GradientStop { position: 1.0; color: orbe.con(nube.tinta, 0) }
                    }
                    PathAngleArc { centerX: 150; centerY: 150; radiusX: 150; radiusY: 150; startAngle: 0; sweepAngle: 360 }
                }
            }
        }

        // el cuadro de luz: rodea el número; capas de suave a viva que giran en sentidos opuestos
        Item {
            id: borde
            width: 248; height: 248
            x: orbe.width / 2 - 124; y: 26
            readonly property real radio: 56        // esquinas
            // en reposo es un hilo tenue; al trabajar se enciende
            readonly property real fuerza: Math.min(1, 0.55 + 0.45 * orbe.ritmo + orbe.destello
                                                    + 0.07 * Math.sin(orbe.reloj * 2.3))
            scale: 1 + 0.015 * Math.sin(orbe.reloj * 2) + 0.07 * orbe.destello
            Repeater {
                model: [ { w: 34, a: 0.07, v: 41 }, { w: 24, a: 0.10, v: -67 }, { w: 16, a: 0.18, v: 53 },
                         { w: 10, a: 0.36, v: -38 }, { w: 5, a: 1.0, v: 74 } ]
                delegate: Shape {
                    id: capa
                    required property var modelData
                    required property int index
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    opacity: capa.modelData.a * borde.fuerza
                             * (capa.index === 4 ? 1 : 0.75 + 0.25 * Math.sin(orbe.reloj * 3 + capa.index * 1.7))
                    ShapePath {
                        strokeColor: "transparent"
                        fillRule: ShapePath.OddEvenFill
                        fillGradient: ConicalGradient {
                            centerX: 124; centerY: 124
                            angle: (orbe.reloj * capa.modelData.v + capa.index * 70) % 360
                            GradientStop { position: 0.00; color: orbe.tono1 }
                            GradientStop { position: 0.17; color: orbe.tono2 }
                            GradientStop { position: 0.33; color: orbe.tono3 }
                            GradientStop { position: 0.50; color: orbe.tono1 }
                            GradientStop { position: 0.67; color: orbe.tono2 }
                            GradientStop { position: 0.83; color: orbe.tono3 }
                            GradientStop { position: 1.00; color: orbe.tono1 }
                        }
                        PathRectangle {
                            x: -capa.modelData.w / 2; y: x
                            width: borde.width + capa.modelData.w; height: width
                            radius: borde.radio + capa.modelData.w / 2
                        }
                        PathRectangle {
                            x: capa.modelData.w / 2; y: x
                            width: borde.width - capa.modelData.w; height: width
                            radius: borde.radio - capa.modelData.w / 2
                        }
                    }
                }
            }
            // destellos que corren por la orilla
            function punto(f) {
                var c = radio, l = width - 2 * c, q = Math.PI * c / 2
                var d = (((f % 1) + 1) % 1) * 4 * (l + q)
                var lado = Math.floor(d / (l + q)) % 4, e = d - lado * (l + q)
                var x, y                                   // lado de arriba y esquina; los demás se giran
                if (e < l) { x = c + e; y = 0 }
                else { var g = (e - l) / c - Math.PI / 2; x = width - c + c * Math.cos(g); y = c + c * Math.sin(g) }
                for (var i = 0; i < lado; i++) { var t = x; x = width - y; y = t }
                return Qt.point(x, y)
            }
            Repeater {
                model: 3
                delegate: Item {
                    id: cometa
                    required property int index
                    anchors.fill: parent
                    opacity: orbe.ritmo
                    visible: opacity > 0
                    Repeater {
                        model: 16
                        delegate: Rectangle {
                            required property int index
                            readonly property point p: borde.punto(orbe.reloj * 0.16 + cometa.index / 3 - index * 0.006)
                            width: 9 * (1 - index / 20); height: width; radius: width / 2
                            x: p.x - width / 2; y: p.y - height / 2
                            color: index < 3 ? "white" : orbe.tono1
                            opacity: Math.pow(1 - index / 16, 1.4)
                        }
                    }
                }
            }
        }

        // lo que dice el centro
        Item {
            id: centro
            anchors.horizontalCenter: parent.horizontalCenter
            y: 52
            width: 300; height: 196
            NumberAnimation on scale { id: salto; from: 0.7; to: 1; duration: 560; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
            Column {
                anchors.centerIn: parent
                opacity: orbe.bien ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 250 } }
                Label { anchors.horizontalCenter: parent.horizontalCenter; color: Theme.sub; font.pixelSize: 15; font.weight: Font.DemiBold
                        text: u.estado === "instalando" ? "Instalando" : u.estado === "nueva" ? "Nueva versión" : "IslaUI" }
                Label { anchors.horizontalCenter: parent.horizontalCenter; color: Theme.text; font.pixelSize: 64; font.weight: Font.Light
                        scale: 1 + 0.025 * orbe.ritmo * Math.sin(orbe.reloj * 2.4)
                        text: u.estado === "instalando" ? Math.round(anillo.v * 100) + "%"
                            : u.estado === "nueva" ? (u.aviso.match(/\d+(\.\d+)*\s*$/) || [u.o.version || "—"])[0]     // la que se ofrece
                            : u.o.version || "—" }
                Rectangle {   // barra de avance con brillo que corre
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 140; height: 7; radius: 3.5; color: Theme.ctl
                    opacity: u.estado === "instalando" ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 400 } }
                    Rectangle {
                        width: Math.max(height, parent.width * anillo.v); height: parent.height; radius: 4; clip: true
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: orbe.tono1 }
                            GradientStop { position: 0.5; color: orbe.tono2 }
                            GradientStop { position: 1; color: orbe.tono3 }
                        }
                        Rectangle {
                            width: 46; height: parent.height
                            x: ((orbe.t * 150) % (parent.width + width)) - width
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: "#00ffffff" }
                                GradientStop { position: 0.5; color: "#b3ffffff" }
                                GradientStop { position: 1; color: "#00ffffff" }
                            }
                        }
                    }
                }
            }
            // palomita que se dibuja sola
            Shape {
                id: marca
                anchors.centerIn: parent
                width: 196; height: 196
                preferredRendererType: Shape.CurveRenderer
                visible: orbe.bien
                property real f: 0
                NumberAnimation { id: palomita; target: marca; property: "f"; from: 0; to: 1; duration: 650; easing.type: Easing.InOutCubic }
                ShapePath {
                    strokeColor: orbe.tono1; strokeWidth: 13; fillColor: "transparent"
                    capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                    startX: 60; startY: 101
                    PathLine { x: 60 + 26 * Math.min(1, marca.f / 0.38); y: 101 + 25 * Math.min(1, marca.f / 0.38) }
                    PathLine { x: 60 + 26 * Math.min(1, marca.f / 0.38) + 52 * Math.max(0, (marca.f - 0.38) / 0.62)
                               y: 101 + 25 * Math.min(1, marca.f / 0.38) - 52 * Math.max(0, (marca.f - 0.38) / 0.62) }
                }
            }
        }

        // confeti al actualizar
        Item {
            id: fiesta
            x: orbe.width / 2 - 150; y: 0; width: 300; height: 300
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
