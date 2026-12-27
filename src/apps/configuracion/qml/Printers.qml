import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

// Impresoras de CUPS con lpstat.
Card {
    id: p
    property string def: (Backend.run("lpstat", ["-d"]).match(/:\s*(\S+)/) || [0, ""])[1]
    property var list: Backend.run("lpstat", ["-p"]).split("\n").map(l => l.match(/^printer\s+(\S+)\s+(.*)$/)).filter(m => m)
                         .map(m => ({ name: m[1], idle: /idle|inactiv/i.test(m[2]), disabled: /disabled/i.test(m[2]) }))

    TextRow { visible: p.list.length === 0; width: parent.width; first: true; icon: "c-impresoras"; label: "No hay impresoras configuradas" }
    Repeater {
        model: p.list
        delegate: TextRow {
            width: parent.width; first: index === 0
            icon: "c-impresoras"
            label: modelData.name
            sub: (modelData.name === p.def ? "Predeterminada · " : "") + (modelData.disabled ? "Desactivada" : modelData.idle ? "Inactiva" : "Imprimiendo")
            GButton {
                visible: modelData.name !== p.def
                text: "Predeterminar"
                onClicked: { Backend.run("lpoptions", ["-d", modelData.name]); p.def = modelData.name }
            }
            GButton { text: "Cola"; onClicked: Backend.launch("kde-print-queue", [modelData.name]) }
        }
    }
    TextRow {
        width: parent.width
        label: "Añadir o configurar impresoras"
        GButton { text: "Añadir impresora…"; primary: true; onClicked: Backend.launch("kde-add-printer", ["--add-printer"]) }
        GButton { text: "Gestionar…"; onClicked: Sys.openKcm("kcm_printer_manager", "Impresoras") }
    }
}
