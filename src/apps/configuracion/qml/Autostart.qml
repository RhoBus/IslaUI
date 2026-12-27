import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

// ~/.config/autostart: activar o desactivar cada entrada (clave Hidden).
Column {
    id: a
    spacing: 14
    property var list: Backend.autostartEntries()
    Card {
        width: parent.width
        TextRow { visible: a.list.length === 0; width: parent.width; first: true; label: "No hay aplicaciones de arranque automático" }
        Repeater {
            model: a.list
            delegate: TextRow {
                width: parent.width; first: index === 0
                icon: modelData.icon
                label: modelData.name
                sub: modelData.exec
                GSwitch { checked: modelData.enabled; onToggled: Backend.setAutostart(modelData.path, checked) }
            }
        }
    }
    Card {
        width: parent.width
        TextRow {
            width: parent.width; first: true
            label: "Añadir aplicaciones o scripts de inicio"
            GButton { text: "Añadir…"; primary: true; onClicked: Sys.openKcm("kcm_autostart", "Arranque automático") }
            GButton { text: "Actualizar"; onClicked: a.list = Backend.autostartEntries() }
        }
    }
}
