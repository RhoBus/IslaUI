import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

// Bluetooth con bluetoothctl.
Column {
    id: b
    spacing: 14
    property bool on: false
    property var devs: []
    property string busy: ""
    property int actId: -1

    function w2g(t) {
        if (/audio|head|speaker/.test(t)) return "g-headphones"
        if (/keyboard/.test(t)) return "g-keyboard"
        if (/mouse|tablet/.test(t)) return "g-mouse"
        if (/phone/.test(t)) return "g-phone"
        return "g-device"
    }
    function refresh() {
        var show = Backend.run("bluetoothctl", ["show"])
        on = /Powered:\s*yes/.test(show)
        var list = []
        Backend.run("bluetoothctl", ["devices", "Paired"]).split("\n").forEach(function (l) {
            var m = l.match(/^Device\s+([0-9A-F:]{17})\s+(.+)$/i)
            if (!m) return
            var info = Backend.run("bluetoothctl", ["info", m[1]])
            var bat = info.match(/Battery Percentage:.*\((\d+)\)/)
            list.push({ mac: m[1], name: m[2], connected: /Connected:\s*yes/.test(info),
                        icon: w2g((info.match(/Icon:\s*(\S+)/) || [0, ""])[1]),
                        battery: bat ? bat[1] : "" })
        })
        devs = list.sort((x, y) => y.connected - x.connected)
    }
    Component.onCompleted: refresh()
    Connections {
        target: Backend
        function onProcessFinished(id, code, out) { if (id === b.actId) { b.busy = ""; b.refresh() } }
    }

    Card {
        width: parent.width
        TextRow {
            width: parent.width; first: true
            icon: "c-bluetooth"
            label: "Bluetooth"
            sub: b.on ? "Activado" : "Desactivado"
            GSwitch { checked: b.on; onToggled: { Backend.run("bluetoothctl", ["power", checked ? "on" : "off"]); b.refresh() } }
        }
    }
    Label { visible: b.on; text: "Mis dispositivos"; color: Theme.text; font.weight: Font.DemiBold; leftPadding: 6 }
    Card {
        width: parent.width
        visible: b.on
        TextRow { visible: b.devs.length === 0; width: parent.width; first: true; label: "No hay dispositivos emparejados" }
        Repeater {
            model: b.devs
            delegate: TextRow {
                width: parent.width; first: index === 0
                icon: modelData.icon
                label: modelData.name
                sub: (modelData.connected ? "Conectado" : "No conectado") + (modelData.battery ? " · Batería " + modelData.battery + " %" : "")
                clickable: true
                onClicked: { b.busy = modelData.mac; b.actId = Backend.runAsync("bluetoothctl", [modelData.connected ? "disconnect" : "connect", modelData.mac]) }
                BusyIndicator { visible: b.busy === modelData.mac; implicitWidth: 22; implicitHeight: 22; running: visible }
                Label { visible: b.busy !== modelData.mac; text: modelData.connected ? "Desconectar" : "Conectar"; color: Theme.accent }
            }
        }
        TextRow {
            width: parent.width
            label: "Añadir un dispositivo nuevo"
            GButton { text: "Emparejar…"; primary: true; onClicked: Backend.launch("bluedevil-wizard", []) }
        }
    }
}
