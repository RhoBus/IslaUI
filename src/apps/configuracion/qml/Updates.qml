import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

// Busca actualizaciones con dnf5 y Flatpak; la instalación se hace en Discover.
Card {
    id: u
    property int dnfId: -1
    property int flatId: -1
    property int pending: 0
    property var pkgs: -1
    property var flats: -1
    property string when: ""

    function check() {
        pkgs = -1; flats = -1; pending = 2
        dnfId = Backend.runAsync("dnf", ["-q", "check-update", "--refresh"])
        flatId = Backend.hasProgram("flatpak") ? Backend.runAsync("flatpak", ["remote-ls", "--updates", "--columns=application"]) : -1
        if (flatId < 0) { flats = 0; pending = 1 }
    }
    Connections {
        target: Backend
        function onProcessFinished(id, code, out) {
            var n = out.split("\n").filter(l => /^\S+\.\S+\s+\S+\s+\S+/.test(l) && !/^(Obsolet|Last metadata|Actualizando|Updating)/i.test(l)).length
            if (id === u.dnfId) { u.pkgs = code === 0 ? 0 : (code === 100 ? n : -2); u.pending-- }
            else if (id === u.flatId) { u.flats = out.split("\n").filter(l => l.trim().length && !/^Application/.test(l)).length; u.pending-- }
            if (u.pending === 0) u.when = new Date().toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
        }
    }

    TextRow {
        width: parent.width; first: true
        icon: u.pending > 0 ? "g-refresh" : (u.pkgs > 0 || u.flats > 0) ? "c-actualizaciones" : "g-check"
        label: u.pending > 0 ? "Buscando actualizaciones…"
             : u.pkgs === -1 ? "Comprueba si hay actualizaciones"
             : u.pkgs === -2 ? "No se pudo consultar dnf"
             : (u.pkgs + u.flats) === 0 ? "El sistema está al día"
             : (u.pkgs + " paquetes y " + u.flats + " Flatpak por actualizar")
        sub: u.when ? "Última comprobación: " + u.when : ""
        BusyIndicator { visible: u.pending > 0; running: visible; implicitWidth: 22; implicitHeight: 22 }
        GButton { text: "Buscar"; enabled: u.pending === 0; onClicked: u.check() }
        GButton { text: "Abrir Discover"; primary: true; onClicked: Backend.launch("plasma-discover", ["--mode", "update"]) }
    }
}
