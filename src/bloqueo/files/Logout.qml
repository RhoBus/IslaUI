/*
 * Menú de apagado estilo iOS para Plasma 6  (Tahoe Power Menu)
 * Sustituye contents/logout/Logout.qml del paquete Look-and-Feel activo.
 * Contrato de ksmserver-logout-greeter: señales logoutRequested, haltRequested,
 * rebootRequested, suspendRequested(int), cancelRequested; contexto: maysd, canLogout, spdMethods.
 */
import QtQuick
import QtQuick.Shapes
import org.kde.plasma.private.sessions

Item {
    id: root

    signal logoutRequested()
    signal haltRequested()
    signal suspendRequested(int spdMethod)
    signal rebootRequested()
    signal rebootRequested2(int opt)
    signal cancelRequested()
    signal lockScreenRequested()
    signal haltUpdateRequested()
    signal rebootUpdateRequested()
    signal cancelSoftwareUpdateRequested()

    // propiedades del contexto (con valores por defecto si no existen, p. ej. en pruebas)
    readonly property bool okShutdown: typeof maysd !== "undefined" ? maysd : true
    readonly property bool okLogout: typeof canLogout !== "undefined" ? canLogout : true
    readonly property bool okSuspend: typeof spdMethods !== "undefined" ? !!spdMethods.SuspendState : true
    readonly property bool es: Qt.locale().name.indexOf("es") === 0
    readonly property real u: Math.max(0.55, Math.min(width / 1440, height / 900))

    // progreso del deslizador activo (0..1): oscurece el fondo y desvanece el resto
    readonly property real slide: Math.max(powerPill.progress, restartPill.progress)
    property bool leaving: false
    function finish(sig) {
        if (leaving) return;
        leaving = true;
        closeAnim.start();
        pending = sig;
    }
    property string pending: ""
    function fire() {
        switch (pending) {
        case "halt": haltRequested(); break;
        case "reboot": rebootRequested(); break;
        case "logout": logoutRequested(); break;
        case "suspend": suspendRequested(2); break;
        case "switch": sm.switchUser(); cancelRequested(); break;
        case "lock": lockScreenRequested(); break;
        default: cancelRequested();
        }
    }

    SessionManagement { id: sm }

    focus: true
    Keys.onEscapePressed: finish("cancel")

    // ---- fondo ----
    Rectangle {
        id: dim
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.55)
        opacity: 0
        MouseArea { anchors.fill: parent; onClicked: root.finish("cancel") }
    }

    Rectangle {      // oscurecimiento extra mientras se desliza
        anchors.fill: parent
        color: "black"
        opacity: root.slide
    }

    // ---- contenido ----
    Item {
        id: content
        anchors.fill: parent
        opacity: 0
        scale: 1.04

        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -Math.round(70 * root.u)
            spacing: Math.round(26 * root.u)

            SlidePill {
                id: powerPill
                fade: restartPill.progress
                enabled: root.okShutdown
                big: true
                label: root.es ? "desliza para apagar" : "slide to power off"
                d: "M12 3v8 M7.3 6.2a7.5 7.5 0 1 0 9.4 0"
                onActivated: root.finish("halt")
            }
            SlidePill {
                id: restartPill
                fade: powerPill.progress
                visible: root.okShutdown
                enabled: root.okShutdown
                red: true
                label: root.es ? "desliza para reiniciar" : "slide to restart"
                d: "M20 12a8 8 0 1 1-2.6-5.9 M20 4v4.5h-4.5"
                onActivated: root.finish("reboot")
            }
        }

        // botones inferiores
        Row {
            opacity: Math.max(0, 1 - root.slide * 1.25)
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(80 * root.u)
            spacing: Math.round(34 * root.u)

            GlassButton {
                label: root.es ? "Bloquear pantalla" : "Lock Screen"
                d: "M7 11V8a5 5 0 0 1 10 0v3 M5.5 11h13a1.5 1.5 0 0 1 1.5 1.5v7a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 19.5v-7A1.5 1.5 0 0 1 5.5 11z"
                onActivated: { root.finish("lock") }
            }
            GlassButton {
                visible: root.okSuspend
                label: root.es ? "Suspender" : "Sleep"
                d: "M20 14.5A8.5 8.5 0 1 1 9.5 4a6.8 6.8 0 0 0 10.5 10.5z"
                onActivated: root.finish("suspend")
            }
            GlassButton {
                visible: sm.canSwitchUser
                label: root.es ? "Cambiar de usuario" : "Switch User"
                d: "M9 11a3.2 3.2 0 1 0 0-6.4 3.2 3.2 0 0 0 0 6.4z M3 20c0-3.3 2.7-5.5 6-5.5s6 2.2 6 5.5 M16.5 5.2a3.2 3.2 0 0 1 0 5.8 M18 14.8c1.9.6 3 2.4 3 5.2"
                onActivated: root.finish("switch")
            }
            GlassButton {
                visible: root.okLogout
                label: root.es ? "Cerrar sesión" : "Log Out"
                d: "M9 4H5v16h4 M16 8l4 4-4 4 M20 12H9"
                onActivated: root.finish("logout")
            }
        }

        // cancelar (X) arriba a la derecha
        Item {
            id: closeBtn
            opacity: Math.max(0, 1 - root.slide * 1.25)
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: Math.round(34 * root.u)
            anchors.rightMargin: Math.round(40 * root.u)
            width: Math.round(64 * root.u); height: width
            Glass {
                anchors.fill: parent
                r: width / 2
                hot: closeMa.pressed ? 2 : (closeMa.containsMouse ? 1 : 0)
            }
            Glyph { anchors.centerIn: parent; width: parent.width * 0.38; height: width; d: "M6 6l12 12 M18 6L6 18"; sw: 2.4 }
            MouseArea { id: closeMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.finish("cancel") }
        }
    }

    // ---- animaciones de entrada / salida ----
    ParallelAnimation {
        running: true
        NumberAnimation { target: dim; property: "opacity"; to: 1; duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.32, 0.72, 0, 1, 1, 1] }
        NumberAnimation { target: content; property: "opacity"; to: 1; duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.32, 0.72, 0, 1, 1, 1] }
        NumberAnimation { target: content; property: "scale"; to: 1; duration: 620; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] }
    }
    SequentialAnimation {
        id: closeAnim
        ParallelAnimation {
            NumberAnimation { target: dim; property: "opacity"; to: 0; duration: 260; easing.type: Easing.InCubic }
            NumberAnimation { target: content; property: "opacity"; to: 0; duration: 220; easing.type: Easing.InCubic }
            NumberAnimation { target: content; property: "scale"; to: 0.97; duration: 260; easing.type: Easing.InCubic }
        }
        ScriptAction { script: root.fire() }
    }

    // =====================================================================
    component SlidePill: Item {
        id: sp
        property string label
        property string d
        property bool red: false
        property bool big: false
        property real fade: 0
        signal activated()
        anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
        width: Math.round(640 * root.u)
        height: Math.round((big ? 100 : 86) * root.u)
        opacity: (enabled ? 1 : 0.4) * Math.max(0, 1 - fade * 1.25)
        readonly property real pad: Math.round(6 * root.u)
        readonly property real knobSize: height - 2 * pad
        readonly property real travel: width - knobSize - 2 * pad
        readonly property real progress: Math.max(0, Math.min(1, (knob.x - pad) / travel))
        readonly property color accent: red ? Qt.rgba(1, 0.23, 0.19, 1) : "white"
        property bool fired: false

        function go() {
            if (fired || root.leaving) return;
            fired = true;
            knob.x = pad + travel;
            sp.activated();
        }

        Glass { anchors.fill: parent; r: height / 2; tint: sp.red ? Qt.rgba(0.55, 0.04, 0.04, 0.55) : Qt.rgba(0, 0, 0, 0) }
        
        // texto con destello que recorre de izquierda a derecha
        Item {
            id: textArea
            x: sp.pad + sp.knobSize
            width: sp.width - x - sp.pad
            height: parent.height
            opacity: Math.max(0, 1 - sp.progress * 1.8)
            Text {
                id: base
                anchors.centerIn: parent
                text: sp.label
                font.pixelSize: Math.round((sp.big ? 32 : 28) * root.u)
                font.weight: Font.Medium
                color: sp.red ? Qt.rgba(1, 0.23, 0.19, 0.6) : Qt.rgba(1, 1, 1, 0.50)
                textFormat: Text.PlainText
            }
            Item {
                id: shine
                height: parent.height
                width: Math.round(90 * root.u)
                clip: true
                visible: !root.leaving
                NumberAnimation on x {
                    from: base.x - shine.width; to: base.x + base.width
                    duration: 2600; loops: Animation.Infinite
                    running: !root.leaving
                }
                Text {
                    x: base.x - shine.x
                    y: base.y
                    text: sp.label
                    font: base.font
                    color: sp.red ? Qt.rgba(1, 0.45, 0.42, 1) : "white"
                    textFormat: Text.PlainText
                }
            }
        }

        // perilla
        Rectangle {
            id: knob
            x: sp.pad; y: sp.pad
            width: sp.knobSize; height: sp.knobSize
            radius: width / 2
            color: sp.red ? Qt.rgba(0.40, 0.04, 0.04, 1) : Qt.rgba(0.11, 0.11, 0.12, 1)
            border.width: Math.max(2, Math.round(2.5 * root.u))
            border.color: sp.red ? Qt.rgba(1, 0.23, 0.19, 0.9) : Qt.rgba(1, 1, 1, 0.85)
            Behavior on x {
                enabled: !drag.active
                NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] }
            }
            Glyph {
                anchors.centerIn: parent
                width: parent.width * 0.44; height: width
                d: sp.d
                tint: sp.red ? Qt.rgba(1, 0.23, 0.19, 1) : "white"
                sw: 2.1
            }
            DragHandler {
                id: drag
                enabled: sp.enabled && !root.leaving && !sp.fired
                target: knob
                xAxis.minimum: sp.pad
                xAxis.maximum: sp.pad + sp.travel
                yAxis.enabled: false
                onActiveChanged: {
                    if (!active) {
                        if (sp.progress > 0.9) sp.go();
                        else knob.x = sp.pad;
                    }
                }
            }
        }
    }

    // Vidrio esmerilado oscuro: relleno translúcido para que se vea el desenfoque del fondo
    component Glass: Item {
        id: gs
        property real r: 20
        property color tint: Qt.rgba(0, 0, 0, 0)
        property int hot: 0          // 0 normal, 1 hover, 2 pulsado
        Rectangle {
            anchors.fill: parent
            radius: gs.r
            color: Qt.rgba(0.20 + gs.hot * 0.06, 0.20 + gs.hot * 0.06, 0.22 + gs.hot * 0.06, 0.58)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.10)
            Rectangle { anchors.fill: parent; radius: parent.radius; color: gs.tint }
        }
    }

    component GlassButton: Item {
        id: gb
        property string label
        property string d
        signal activated()
        width: Math.round(150 * root.u)
        height: circle.height + lbl.height + Math.round(16 * root.u)
        Item {
            id: circle
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(92 * root.u); height: width
            scale: gbm.pressed ? 0.93 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }
            Glass { anchors.fill: parent; r: width / 2; hot: gbm.pressed ? 2 : (gbm.containsMouse ? 1 : 0) }
            Glyph { anchors.centerIn: parent; width: parent.width * 0.40; height: width; d: gb.d; sw: 2 }
        }
        Text {
            id: lbl
            anchors.top: circle.bottom
            anchors.topMargin: Math.round(16 * root.u)
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: gb.label
            color: Qt.rgba(1, 1, 1, 0.92)
            font.pixelSize: Math.round(19 * root.u)
            font.weight: Font.Medium
            textFormat: Text.PlainText
        }
        MouseArea { id: gbm; anchors.fill: parent; hoverEnabled: true; enabled: !root.leaving; onClicked: gb.activated() }
    }

    component Glyph: Item {
        id: gl
        property string d
        property color tint: "white"
        property real sw: 1.9
        Shape {
            width: 24; height: 24
            scale: gl.width / 24
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: gl.tint
                strokeWidth: gl.sw
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: gl.d }
            }
        }
    }
}
