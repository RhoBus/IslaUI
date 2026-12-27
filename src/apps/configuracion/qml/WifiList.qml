import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Cristal
import CristalBackend

// Wi‑Fi con nmcli: encender/apagar, escanear, conectar y desconectar.
Column {
    id: w
    spacing: 14
    property bool on: Backend.run("nmcli", ["radio", "wifi"]).trim() === "enabled"
    property var nets: []
    property var known: []
    property int scanId: -1
    property int actId: -1
    property string busy: ""
    property string msg: ""

    // nmcli -t separa con ':' y escapa '\:'
    function splitT(l) {
        var out = [], cur = ""
        for (var i = 0; i < l.length; i++) {
            if (l[i] === "\\" && i + 1 < l.length) { cur += l[++i]; continue }
            if (l[i] === ":") { out.push(cur); cur = ""; continue }
            cur += l[i]
        }
        out.push(cur)
        return out
    }
    function scan() {
        if (!on) { nets = []; return }
        known = Backend.run("nmcli", ["-t", "-f", "NAME,TYPE", "connection", "show"]).split("\n")
            .map(splitT).filter(p => p[1] === "802-11-wireless").map(p => p[0])
        scanId = Backend.runAsync("nmcli", ["-t", "-f", "IN-USE,SSID,SECURITY,SIGNAL", "device", "wifi", "list", "--rescan", "auto"])
    }
    function connectTo(n, pass) {
        busy = n.ssid; msg = ""
        if (n.active) actId = Backend.runAsync("nmcli", ["connection", "down", "id", n.ssid])
        else if (known.indexOf(n.ssid) >= 0) actId = Backend.runAsync("nmcli", ["connection", "up", "id", n.ssid])
        else if (pass !== undefined) actId = Backend.runAsync("nmcli", ["device", "wifi", "connect", n.ssid, "password", pass])
        else actId = Backend.runAsync("nmcli", ["device", "wifi", "connect", n.ssid])
    }

    Connections {
        target: Backend
        function onProcessFinished(id, code, out) {
            if (id === w.scanId) {
                var seen = {}, list = []
                out.split("\n").forEach(function (l) {
                    var p = w.splitT(l)
                    if (p.length < 4 || !p[1] || seen[p[1]]) return
                    seen[p[1]] = 1
                    list.push({ active: p[0] === "*", ssid: p[1], secure: p[2] !== "" && p[2] !== "--", signal: parseInt(p[3]) || 0 })
                })
                list.sort((a, b) => (b.active - a.active) || (b.signal - a.signal))
                w.nets = list
            } else if (id === w.actId) {
                w.busy = ""
                w.msg = code === 0 ? "" : "No se pudo conectar: " + out.trim().split("\n").pop()
                w.scan()
            }
        }
    }
    Component.onCompleted: scan()
    Timer { interval: 15000; running: w.visible && w.on; repeat: true; onTriggered: w.scan() }

    Card {
        width: parent.width
        TextRow {
            width: parent.width; first: true
            icon: "c-wifi"
            label: "Wi‑Fi"
            sub: w.on ? (w.nets.length && w.nets[0].active ? "Conectado a " + w.nets[0].ssid : "Activado") : "Desactivado"
            GSwitch {
                checked: w.on
                onToggled: {
                    Backend.run("nmcli", ["radio", "wifi", checked ? "on" : "off"])
                    w.on = checked
                    scanDelay.start()
                }
            }
        }
    }
    Timer { id: scanDelay; interval: 1500; onTriggered: w.scan() }

    Label { visible: !!w.msg; text: w.msg; color: "#e5484d"; leftPadding: 8; width: parent.width; wrapMode: Text.WordWrap }

    Label { visible: w.on; text: "Redes disponibles"; color: Theme.text; font.weight: Font.DemiBold; leftPadding: 6 }
    Card {
        width: parent.width
        visible: w.on
        TextRow {
            visible: w.nets.length === 0
            width: parent.width; first: true
            label: "Buscando redes…"
            BusyIndicator { implicitWidth: 22; implicitHeight: 22; running: true }
        }
        Repeater {
            model: w.nets
            delegate: TextRow {
                width: parent.width
                first: index === 0
                icon: "g-wifi-" + (modelData.signal > 75 ? 4 : modelData.signal > 50 ? 3 : modelData.signal > 25 ? 2 : 1) + (modelData.secure ? "-lock" : "")
                label: modelData.ssid
                sub: modelData.active ? "Conectada" : (w.known.indexOf(modelData.ssid) >= 0 ? "Guardada" : (modelData.secure ? "Protegida" : "Abierta"))
                clickable: true
                onClicked: {
                    if (!modelData.active && modelData.secure && w.known.indexOf(modelData.ssid) < 0) { pw.net = modelData; pw.open() }
                    else w.connectTo(modelData)
                }
                BusyIndicator { visible: w.busy === modelData.ssid; implicitWidth: 22; implicitHeight: 22; running: visible }
                Label { text: modelData.active ? "Desconectar" : "Conectar"; color: Theme.accent; visible: w.busy !== modelData.ssid }
            }
        }
    }

    Popup {
        id: pw
        property var net: ({})
        x: (w.width - width) / 2
        y: 60
        modal: true
        width: 360
        padding: 20
        onOpened: pass.forceActiveFocus()
        background: Rectangle { radius: 16; color: Theme.popup; border.color: Theme.line }
        contentItem: Column {
            spacing: 12
            Label { text: "Contraseña de «" + (pw.net.ssid || "") + "»"; color: Theme.text; font.weight: Font.Bold; width: parent.width; wrapMode: Text.WordWrap }
            TextField {
                id: pass
                width: parent.width
                echoMode: TextInput.Password
                color: Theme.text
                placeholderText: "Contraseña"
                background: Rectangle { radius: 8; color: Theme.ctl; border.color: pass.activeFocus ? Theme.accent : Theme.line }
                Keys.onReturnPressed: ok.clicked()
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                GButton { text: "Cancelar"; onClicked: { pass.text = ""; pw.close() } }
                GButton { id: ok; text: "Conectar"; primary: true; enabled: pass.text.length >= 8
                          onClicked: { w.connectTo(pw.net, pass.text); pass.text = ""; pw.close() } }
            }
        }
    }
}
