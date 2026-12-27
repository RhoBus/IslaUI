import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

Card {
    id: c
    property var b: Backend.battery()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: c.b = Backend.battery() }

    TextRow {
        width: parent.width; first: true
        visible: !c.b.present
        icon: "g-plug"
        label: "Este equipo no tiene batería"
        sub: "Funciona siempre conectado a la corriente"
    }
    Item {
        visible: c.b.present
        width: parent.width; height: 96
        Row {
            anchors.left: parent.left; anchors.leftMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 18
            Rectangle {
                width: 150; height: 52; radius: 12
                color: "transparent"
                border.width: 2; border.color: Theme.sub
                Rectangle {
                    x: 5; y: 5; height: parent.height - 10; radius: 7
                    width: (parent.width - 10) * (c.b.percent || 0) / 100
                    color: c.b.percent <= 15 ? "#e5484d" : c.b.status === "Charging" ? "#30a46c" : "#46a758"
                }
                Rectangle { x: parent.width + 2; y: 17; width: 5; height: 18; radius: 2; color: Theme.sub }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Label { text: (c.b.percent || 0) + " %"; color: Theme.text; font.pointSize: Qt.application.font.pointSize * 2; font.weight: Font.Bold }
                Label {
                    color: Theme.sub
                    text: {
                        if (!c.b.present) return ""
                        var h = c.b.hours || 0, s = ({ Charging: "Cargando", Discharging: "Con batería", Full: "Carga completa", "Not charging": "Conectado, sin cargar" })[c.b.status] || c.b.status
                        if (h > 0 && c.b.status !== "Full") s += " · " + Math.floor(h) + " h " + Math.round((h % 1) * 60) + " min " + (c.b.status === "Charging" ? "para llenarse" : "restantes")
                        return s
                    }
                }
            }
        }
    }
    TextRow {
        width: parent.width
        visible: c.b.present
        label: "Salud de la batería"
        sub: c.b.model || ""
        Label { text: (c.b.health || 0) + " %"; color: Theme.sub }
    }
}
