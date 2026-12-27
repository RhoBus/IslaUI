import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

Card {
    id: u
    property var me: Backend.user()
    Column {
        width: parent.width
        topPadding: 22; bottomPadding: 16
        spacing: 6
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 84; height: 84; radius: 42
            color: Theme.accent
            Label { anchors.centerIn: parent; visible: !av.visible; text: (u.me.name || "?").slice(0, 1).toUpperCase()
                    color: Theme.onAccent; font.pointSize: 30; font.bold: true }
            Image { id: av; anchors.fill: parent; source: u.me.avatar ? "file://" + u.me.avatar : ""
                    visible: status === Image.Ready; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(168, 168) }
        }
        Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: u.me.name; color: Theme.text
                font.pointSize: Qt.application.font.pointSize * 1.5; font.weight: Font.Bold }
        Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: Theme.sub
                text: (u.me.admin ? "Administrador" : "Usuario estándar") + " · " + u.me.login }
    }
    TextRow {
        width: parent.width
        label: "Equipo"
        Label { text: u.me.host; color: Theme.sub }
    }
    TextRow {
        width: parent.width
        label: "Cambiar contraseña"
        clickable: true; chevron: true
        onClicked: Sys.openKcm("kcm_users", "Usuarios")
    }
}
