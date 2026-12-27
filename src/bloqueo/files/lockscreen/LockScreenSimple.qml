// Respaldo del bloqueo de IslaUI: el mismo diseño usando solo Qt. Se carga si LockScreenUi.qml no puede
// (otra versión de Plasma o falta un módulo), para no caer en la pantalla de emergencia.
// La contraseña la sigue comprobando kscreenlocker: solo se desbloquea cuando él dice que es correcta.
import QtQuick
import QtQuick.Effects

MouseArea {
    id: simple
    property bool awake: false
    property date now: new Date()
    property string pending: ""
    readonly property var auth: authenticator

    function wake() {
        awake = true
        sleepTimer.restart()
        auth.startAuthenticating()
        view.passwordField.forceActiveFocus()
    }
    function say(t) { if (t) { root.notification = t; wake() } }

    hoverEnabled: true
    cursorShape: awake ? Qt.ArrowCursor : Qt.BlankCursor
    onPressed: wake()
    property int moves: 0
    onPositionChanged: if (++moves > 1) wake()

    Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: simple.now = new Date() }
    Timer {
        id: sleepTimer
        interval: 10000
        onTriggered: if (view.password.length === 0) { simple.awake = false; simple.auth.stopAuthenticating() } else restart()
    }
    Timer { id: clearMsg; interval: 3000; onTriggered: root.notification = "" }

    Connections {
        target: simple.auth
        ignoreUnknownSignals: true
        function onSucceeded() { Qt.quit() }
        function onFailed(kind) {
            if (kind) return        // huella y similares
            view.busy = false
            view.password = ""
            simple.say(view.es ? "No se pudo desbloquear" : "Unlocking failed")
            clearMsg.restart()
            simple.auth.startAuthenticating()
        }
        function onInfoMessageChanged() { simple.say(simple.auth.infoMessage) }
        function onErrorMessageChanged() { simple.say(simple.auth.errorMessage) }
        function onPromptForSecretChanged() { view.passwordField.forceActiveFocus() }
        function onPamTimeoutChanged() {
            if (!simple.auth.pamTimeout && simple.pending.length > 0) {
                simple.auth.respond(simple.pending)
                simple.pending = ""
                view.busy = false
            }
        }
    }

    Item {
        id: back
        anchors.fill: parent
        property real factor: simple.awake ? 1 : 0
        Behavior on factor { NumberAnimation { duration: 500; easing.type: Easing.InOutQuad } }
        MultiEffect {
            anchors.fill: parent
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 48
            blur: back.factor
            Component.onCompleted: if (typeof wallpaper !== "undefined") source = wallpaper
        }
        Rectangle { anchors.fill: parent; color: "black"; opacity: 0.22 + 0.12 * back.factor }
    }

    TahoeView {
        id: view
        anchors.fill: parent
        active: simple.awake
        userName: typeof kscreenlocker_userName !== "undefined" ? kscreenlocker_userName : ""
        userImage: typeof kscreenlocker_userImage !== "undefined" && kscreenlocker_userImage !== ""
                   ? "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/") : ""
        timeText: Qt.locale().toString(simple.now, "h:mm AP").split(" ")[0]
        ampmText: Qt.locale().toString(simple.now, "AP").toLowerCase()
        dateText: Qt.locale().toString(simple.now, es ? "dddd d 'de' MMMM" : "dddd d MMMM")
        glassSource: back
        canSuspend: false
        canSwitchUser: false
        notification: root.notification
        onPasswordChanged: if (password.length > 0) sleepTimer.restart()
        onSubmit: password => {
            if (simple.auth.pamTimeout) { simple.pending = password; busy = true }
            else simple.auth.respond(password)
        }
    }

    Keys.onPressed: event => { simple.wake(); event.accepted = false }
    Keys.onEscapePressed: { view.password = ""; simple.awake = false }
    Component.onCompleted: { forceActiveFocus() }
}
