// Progreso de copiar / mover / descargar, como una actividad en vivo de la píldora.
// Con música sonando se desprende una gota a un lado con el anillo de progreso (tarjeta al acercarse);
// sin música lo muestra la propia píldora (ver main.qml).
// Al pedir showJobs, la isla queda como la receptora de KDE y ya no sale la ventanita suelta.
import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager

Item {
    id: jroot
    property var host
    property var compact
    property var pill
    property int extraY: 0      // baja para no tapar las notificaciones

    property var lead: null     // la primera tarea: es la que se ve en la gota
    readonly property bool split: !!host && host.barMode && host.mediaActive
    property bool peek: false   // con gota: la tarjeta solo al acercarse o tocarla
    // con una ventana maximizada la barra (y la píldora) se esconden: entonces va en tarjeta aparte
    property var barWin: compact ? compact.Window.window : null
    readonly property bool floating: !!barWin && barWin.maximized === true && !barWin.raised && !!lead
    readonly property bool cardOpen: peek || floating      // o se abre al dejar presionada la píldora
    readonly property bool covering: !split && !floating && !!lead && (lead.open === true || lead.mh > 0.14)   // como el reproductor
    function openFromHold() { peek = true; holdGrace.restart() }
    Timer { id: holdGrace; interval: 4000; onTriggered: if (!jroot.overCard) jroot.peek = false }
    onLeadChanged: if (!lead) peek = false
    function togglePause() {
        if (!lead) return
        var i = jobs.index(lead.index, 0)
        if (lead.paused) jobs.resumeJob(i); else jobs.suspendJob(i)
    }
    function cancel() { if (lead) jobs.killJob(jobs.index(lead.index, 0)) }
    property bool overBubble: false
    property bool overCard: false
    onOverBubbleChanged: hoverChanged()
    onOverCardChanged: hoverChanged()
    onSplitChanged: peek = false
    function hoverChanged() {
        if (overBubble || overCard) { unpeek.stop(); if (overBubble) peek = true }
        else unpeek.restart()
    }
    Timer { id: unpeek; interval: 700; onTriggered: jroot.peek = false }
    onCardOpenChanged: if (cardOpen) win.place(); else linger.restart()
    Timer { id: linger; interval: 480 }     // lo que tarda en volver a ser píldora
    onCoveringChanged: if (!covering && host && host.kickPill) host.kickPill()      // la píldora «absorbe» la tarjeta

    NotificationManager.Notifications {
        id: jobs
        showNotifications: false
        showJobs: true
        showExpired: false; showDismissed: false
        groupMode: NotificationManager.Notifications.GroupDisabled
    }

    function bytes(n) {
        var u = ["B", "KB", "MB", "GB", "TB"], i = 0
        n = Number(n) || 0
        while (n >= 1000 && i < 4) { n /= 1000; i++ }
        return (i ? n.toFixed(1).replace(".", ",") : Math.round(n)) + " " + u[i]
    }
    function fileName(u) {
        var s = String(u || "").replace(/\/+$/, "")
        s = s.substring(s.lastIndexOf("/") + 1)
        try { return decodeURIComponent(s) } catch (e) { return s }
    }

    PlasmaCore.Dialog {
        id: win
        visible: rep.count > 0 && (jroot.cardOpen || linger.running)
        location: PlasmaCore.Types.Floating
        backgroundHints: PlasmaCore.Types.NoBackground
        type: jroot.floating || (jroot.barWin && jroot.barWin.raised === true) ? PlasmaCore.Dialog.Notification
                                                                  : PlasmaCore.Dialog.Normal
        flags: Qt.WindowDoesNotAcceptFocus
        property real top: 60
        function place() {
            var c = jroot.compact, p = c ? c.panelWin : null
            var screenTop = c ? c.Screen.virtualY : 0
            top = !p ? screenTop + 70 : (jroot.host.barMode ? p.y + 46 : p.y + p.height + 8)
            if (p && jroot.floating) { top = p.y + 4; return }
            // abierta desde la píldora, crece desde donde ella está
            if (!jroot.split && p && jroot.host.barMode && jroot.pill) top = p.y + jroot.pill.mapToItem(null, 0, 0).y - 6
        }
        onVisibleChanged: if (visible) place()
        x: {
            var c = jroot.compact, p = c ? c.panelWin : null
            return p ? Math.round(p.x + p.width / 2 - width / 2)
                     : Math.round((c ? c.Screen.virtualX : 0) + ((c ? c.Screen.width : Screen.width) - width) / 2)
        }
        y: Math.round(top + jroot.extraY)

        mainItem: Item {
            id: box
            // tamaño fijo por número de tareas: redimensionar en plena animación hace parpadear el desenfoque
            readonly property int wantedH: jroot.floating ? Math.max(1, Math.min(3, rep.count)) * 108 + 12 : 220
            implicitWidth: 422; implicitHeight: wantedH
            Layout.minimumWidth: 422; Layout.maximumWidth: 422
            Layout.minimumHeight: wantedH; Layout.maximumHeight: wantedH

            Frost { id: frost; target: box; running: win.visible; interval: 16; eager: true }

            HoverHandler { onHoveredChanged: jroot.overCard = hovered }
            Column {
                width: parent.width
                y: 6
                spacing: 8
                Repeater {
                    id: rep
                    model: jobs
                    onItemAdded: jroot.lead = rep.itemAt(0)
                    onItemRemoved: jroot.lead = rep.count > 0 ? rep.itemAt(0) : null
                    delegate: Item {
                        id: card
                        required property int index
                        required property var model
                        readonly property var job: model.jobDetails || null
                        readonly property bool done: model.jobState === NotificationManager.Notifications.JobStateStopped
                        readonly property bool paused: model.jobState === NotificationManager.Notifications.JobStateSuspended
                        readonly property bool failed: done && (model.jobError || 0) > 1    // 1 = cancelado por el usuario
                        readonly property bool cancelled: done && model.jobError === 1
                        readonly property real frac: done && !model.jobError ? 1 : Math.max(0, Math.min(1, (model.percentage || 0) / 100))
                        readonly property string what: job ? jroot.fileName(job.descriptionUrl || job.effectiveDestUrl || job.destUrl) : ""
                        readonly property string title: failed ? "No se pudo completar" : (cancelled ? "Cancelado" : (done ? "Listo"
                                : (paused ? "En pausa" : (model.summary || "Transfiriendo"))))
                        readonly property string icon: model.applicationIconName || "folder"
                        readonly property bool canPause: !!model.suspendable
                        readonly property bool canStop: !!model.killable
                        // desde la píldora la tarjeta mide lo mismo que el reproductor; con ventana maximizada, compacta
                        readonly property bool big: !jroot.floating
                        readonly property real cw: big ? 366 : 360
                        readonly property real ch: big ? 184 : 100
                        width: cw; height: ch
                        x: (422 - cw) / 2
                        visible: big ? index === 0 : index < 3

                        // 0 = del tamaño de la píldora, 1 = tarjeta completa
                        property bool leaving: false
                        property bool born: false
                        // la misma transformación líquida del reproductor de la píldora:
                        // el ancho va un poco por delante del alto y el contenido se enfoca al abrir
                        readonly property bool open: born && !leaving && jroot.cardOpen
                        property real mw: open ? 1 : 0
                        Behavior on mw { NumberAnimation { duration: card.open ? 460 : 400; easing.type: Easing.OutBack
                                easing.overshoot: card.open ? 1.15 : 0.9 } }
                        property real mh: open ? 1 : 0
                        Behavior on mh { NumberAnimation { duration: card.open ? 580 : 440; easing.type: Easing.OutBack
                                easing.overshoot: card.open ? 1.35 : 0.7 } }
                        property real tl: open ? 1 : 0
                        Behavior on tl { NumberAnimation { duration: card.open ? 640 : 220; easing.type: Easing.Linear } }
                        function clamp(x) { return Math.max(0, Math.min(1, x)) }
                        function rv(d) { var x = clamp((tl - 0.12 - d * 0.6) / 0.6) - 1; return 1 + 1.9 * x * x * x + 0.9 * x * x }
                        function st(d) { return clamp(rv(d) * 1.5) }
                        readonly property real fromW: jroot.split || jroot.floating ? 180 : 330
                        Component.onCompleted: { born = true; claim() }
                        // ¿es el envío que lanzó IslaDrop? entonces él avisa con su sonido
                        property bool isDrop: false
                        readonly property bool fromPhone: /connect/i.test(String(model.applicationName || "") + " " + String(model.applicationIconName || ""))
                        onFromPhoneChanged: claim()
                        function claim() { if (!isDrop && fromPhone && !done && jroot.host) isDrop = jroot.host.dropJobSeen() }
                        onDoneChanged: {
                            if (!done) return
                            bye.restart()
                            if (isDrop) { isDrop = false; jroot.host.dropEnd(!model.jobError) }
                        }
                        Timer { id: bye; interval: card.failed ? 8000 : (card.cancelled ? 300 : 1800)
                                running: card.done; onTriggered: { card.leaving = true; gone.start() } }
                        Timer { id: gone; interval: 460; onTriggered: jobs.close(jobs.index(card.index, 0)) }

                        Rectangle {
                            id: glass
                            property bool isGlass: true
                            width: Math.max(32, card.fromW + (card.cw - card.fromW) * card.mw)
                            height: Math.max(29, 32 + (card.ch - 32) * card.mh)
                            anchors.horizontalCenter: parent.horizontalCenter
                            radius: Math.min(height / 2, width / 2, 16 + ((card.big ? 40 : 26) - 16) * card.clamp(card.mh))
                            opacity: card.open ? 1 : card.clamp(card.mh / 0.14)
                            color: Qt.alpha(Kirigami.Theme.backgroundColor, frost.ok ? 0.26 : 0.94)
                            border.width: 1
                            border.color: Qt.alpha(Kirigami.Theme.textColor, 0.12)
                            clip: true
                            LiquidRimVivo { radius: parent.radius }

                            // ---------- la cara grande, con la misma disposición que el reproductor ----------
                            Item {
                                id: face
                                visible: card.big
                                width: card.cw; height: card.ch
                                x: (parent.width - width) / 2
                                transformOrigin: Item.Top
                                scale: 0.86 + 0.14 * card.clamp(card.mw)
                                opacity: card.clamp((card.mh - 0.45) / 0.45)
                                layer.enabled: card.tl < 0.999
                                layer.smooth: true
                                layer.effect: MultiEffect {
                                    blurEnabled: true
                                    blurMax: 32
                                    blur: 1 - card.clamp((card.tl - 0.25) / 0.75)
                                }
                                Kirigami.Icon {
                                    x: 22; y: 19; width: 60; height: 60
                                    opacity: card.st(0.05)
                                    source: card.failed ? "dialog-error" : (card.done ? "emblem-success" : card.icon)
                                }
                                Text {
                                    x: 96; y: 28; width: parent.width - 118
                                    opacity: card.st(0.10)
                                    text: card.title
                                    color: Kirigami.Theme.textColor
                                    font.pixelSize: 17; font.weight: Font.Bold; elide: Text.ElideRight
                                }
                                Text {
                                    x: 96; y: 52; width: parent.width - 118
                                    opacity: card.st(0.16) * 0.7
                                    text: card.failed ? (card.model.body || "") : card.what
                                    color: Kirigami.Theme.textColor
                                    font.pixelSize: 13; elide: Text.ElideMiddle
                                }
                                Item {
                                    x: 22; y: 92; width: parent.width - 44; height: 28
                                    opacity: card.st(0.22)
                                    Rectangle {
                                        width: parent.width; height: 6; radius: 3
                                        color: Qt.alpha(Kirigami.Theme.textColor, 0.16)
                                        Rectangle {
                                            height: parent.height; radius: 3
                                            width: Math.max(height, parent.width * card.frac)
                                            color: card.failed ? "#ff453a" : (card.done ? "#30d158" : (card.paused ? "#ff9f0a" : "#0a84ff"))
                                            Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                                        }
                                    }
                                    Text {
                                        y: 12
                                        text: Math.round(card.frac * 100) + " %"
                                        color: Kirigami.Theme.textColor; opacity: 0.65; font.pixelSize: 11
                                    }
                                    Text {
                                        y: 12; anchors.right: parent.right
                                        text: {
                                            var j = card.job, t = ""
                                            if (j && j.totalBytes > 0) t = jroot.bytes(j.processedBytes) + " de " + jroot.bytes(j.totalBytes)
                                            if (j && j.speed > 0 && !card.done && !card.paused) t += " · " + jroot.bytes(j.speed) + "/s"
                                            return t
                                        }
                                        color: Kirigami.Theme.textColor; opacity: 0.65; font.pixelSize: 11
                                    }
                                }
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 130
                                    spacing: 22
                                    RoundButton {
                                        width: 40; height: 40; radius: 20
                                        visible: !!(card.job && String(card.job.destUrl || ""))
                                        iconName: "folder-open-symbolic"
                                        opacity: card.st(0.28)
                                        onTapped: Qt.openUrlExternally(card.job.destUrl)
                                    }
                                    RoundButton {
                                        width: 40; height: 40; radius: 20
                                        visible: !card.done && card.canPause
                                        glyph: card.paused ? "play" : "pause"
                                        opacity: card.st(0.32)
                                        onTapped: card.paused ? jobs.resumeJob(jobs.index(card.index, 0)) : jobs.suspendJob(jobs.index(card.index, 0))
                                    }
                                    RoundButton {
                                        width: 40; height: 40; radius: 20
                                        visible: !card.done && card.canStop
                                        glyph: "close"
                                        opacity: card.st(0.36)
                                        onTapped: jobs.killJob(jobs.index(card.index, 0))
                                    }
                                }
                            }
                            RowLayout {
                                visible: !card.big
                                // medidas fijas de la tarjeta abierta: el cristal la va descubriendo
                                width: 332; height: 72
                                x: (parent.width - width) / 2; y: 14
                                spacing: 12
                                transformOrigin: Item.Top
                                scale: 0.86 + 0.14 * card.clamp(card.mw)
                                opacity: card.clamp((card.mh - 0.45) / 0.45)
                                layer.enabled: card.tl < 0.999
                                layer.smooth: true
                                layer.effect: MultiEffect {
                                    blurEnabled: true
                                    blurMax: 32
                                    blur: 1 - card.clamp((card.tl - 0.25) / 0.75)
                                }

                                Kirigami.Icon {
                                    Layout.preferredWidth: 40; Layout.preferredHeight: 40
                                    opacity: card.st(0.05)
                                    source: card.failed ? "dialog-error" : (card.done ? "emblem-success" : (card.model.applicationIconName || "folder"))
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    opacity: card.st(0.14)
                                    Text {
                                        Layout.fillWidth: true
                                        text: card.title
                                        color: Kirigami.Theme.textColor
                                        font.pixelSize: 14; font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: card.failed ? (card.model.body || "") : card.what
                                        color: Kirigami.Theme.textColor; opacity: 0.75
                                        font.pixelSize: 12; elide: Text.ElideMiddle
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true; Layout.preferredHeight: 6
                                        radius: 3
                                        color: Qt.alpha(Kirigami.Theme.textColor, 0.16)
                                        Rectangle {
                                            height: parent.height; radius: 3
                                            width: Math.max(height, parent.width * card.frac)
                                            color: card.failed ? "#ff453a" : (card.done ? "#30d158" : (card.paused ? "#ff9f0a" : "#0a84ff"))
                                            Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                                        }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: {
                                            var t = Math.round(card.frac * 100) + " %"
                                            var j = card.job
                                            if (j && j.totalBytes > 0) t += " · " + jroot.bytes(j.processedBytes) + " de " + jroot.bytes(j.totalBytes)
                                            if (j && j.speed > 0 && !card.done && !card.paused) t += " · " + jroot.bytes(j.speed) + "/s"
                                            return t
                                        }
                                        color: Kirigami.Theme.textColor; opacity: 0.6
                                        font.pixelSize: 11; elide: Text.ElideRight
                                    }
                                }
                                RoundButton {
                                    visible: !!(card.job && String(card.job.destUrl || ""))
                                    iconName: "folder-open-symbolic"
                                    opacity: card.st(0.24)
                                    onTapped: Qt.openUrlExternally(card.job.destUrl)
                                }
                                RoundButton {
                                    visible: !card.done && !!card.model.suspendable
                                    glyph: card.paused ? "play" : "pause"
                                    opacity: card.st(0.30)
                                    onTapped: card.paused ? jobs.resumeJob(jobs.index(card.index, 0)) : jobs.suspendJob(jobs.index(card.index, 0))
                                }
                                RoundButton {
                                    visible: !card.done && !!card.model.killable
                                    glyph: "close"
                                    opacity: card.st(0.36)
                                    onTapped: jobs.killJob(jobs.index(card.index, 0))
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------- La gota que se desprende de la píldora ----------
    Item {
        id: drop
        readonly property real d: jroot.pill ? jroot.pill.height : 32
        property real s: jroot.split && jroot.lead && !jroot.lead.leaving ? 1 : 0
        Behavior on s { NumberAnimation { duration: 620; easing.type: Easing.InOutCubic } }
        onSChanged: if (s === 1 && jroot.host && jroot.host.kickPill) jroot.host.kickPill()
        readonly property real edge: jroot.pill ? jroot.pill.x + jroot.pill.width : 0
        readonly property real cy: jroot.pill ? jroot.pill.y + jroot.pill.height / 2 : 0
        readonly property real cx: edge - d / 2 + s * (d + 9)
        visible: s > 0.01

        DropNeck {
            x: drop.edge - 8
            width: Math.max(0, drop.cx - x); height: jroot.height
            cx: drop.cx - x; cy: drop.cy
            r: drop.d / 2
            n: 0.8 * (1 - Math.max(0, Math.min(1, (drop.s - 0.55) / 0.4)))
            tint: bubble.color
            blurred: false
        }
        Rectangle {
            id: bubble
            property bool isGlass: true
            // se estira mientras tira de la píldora y recupera su forma al soltarse
            readonly property real stretch: Math.sin(Math.PI * drop.s) * drop.d * 0.22
            width: drop.d + stretch; height: drop.d - stretch * 0.4
            x: drop.cx - width / 2; y: drop.cy - height / 2
            radius: height / 2
            opacity: Math.min(1, drop.s * 3)
            color: Qt.alpha(Kirigami.Theme.textColor, 0.10)
            LiquidRimVivo { radius: parent.radius; k: 1.45 }

            readonly property real frac: jroot.lead ? jroot.lead.frac : 0
            readonly property color ring: !jroot.lead ? "#0a84ff" : (jroot.lead.failed ? "#ff453a"
                    : (jroot.lead.done ? "#30d158" : (jroot.lead.paused ? "#ff9f0a" : "#0a84ff")))
            onFracChanged: arc.requestPaint()
            onRingChanged: arc.requestPaint()
            Canvas {
                id: arc
                anchors.centerIn: parent
                width: drop.d - 8; height: width
                onWidthChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d"), m = width / 2, r = m - 2
                    c.reset()
                    c.lineWidth = 3; c.lineCap = "round"
                    c.strokeStyle = "rgba(255,255,255,0.18)"
                    c.beginPath(); c.arc(m, m, r, 0, 2 * Math.PI); c.stroke()
                    c.strokeStyle = bubble.ring
                    c.beginPath(); c.arc(m, m, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.max(0.02, bubble.frac)); c.stroke()
                }
            }
            Text {
                anchors.centerIn: parent
                text: !jroot.lead ? "" : (jroot.lead.failed ? "!" : (jroot.lead.done ? "✓" : Math.round(bubble.frac * 100)))
                color: Kirigami.Theme.textColor
                font.pixelSize: jroot.lead && jroot.lead.done ? 13 : 9
                font.weight: Font.DemiBold
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                enabled: drop.s > 0.9
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onContainsMouseChanged: jroot.overBubble = containsMouse
                onClicked: jroot.peek = true
            }
        }
    }

    component RoundButton: Rectangle {
        id: btn
        property string glyph
        property string iconName
        signal tapped()
        width: 30; height: 30
        Layout.preferredWidth: 30; Layout.preferredHeight: 30
        radius: 15
        color: Qt.alpha(Kirigami.Theme.textColor, ma.pressed ? 0.30 : (ma.containsMouse ? 0.22 : 0.12))
        Kirigami.Icon {
            anchors.centerIn: parent
            width: 16; height: 16
            visible: btn.iconName !== ""
            source: btn.iconName
        }
        Image {
            visible: btn.iconName === ""
            anchors.centerIn: parent
            width: 14; height: 14
            sourceSize: Qt.size(28, 28)
            source: jroot.host && btn.glyph !== "" ? jroot.host.osdSvg(btn.glyph, Kirigami.Theme.textColor) : ""
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.tapped() }
    }
}
