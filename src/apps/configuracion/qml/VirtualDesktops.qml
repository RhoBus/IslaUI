import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

// Escritorios virtuales: lista desde kwinrc y cambios por D-Bus a KWin.
Card {
    id: v
    readonly property string svc: "org.kde.KWin"
    readonly property string path: "/VirtualDesktopManager"
    readonly property string iface: "org.kde.KWin.VirtualDesktopManager"
    property var desks: []
    property int rows: 1

    function load() {
        var n = Sys.cfgRead(["kwinrc", "Desktops", "Number"], 1), out = []
        for (var i = 1; i <= n; i++)
            out.push({ id: Sys.cfgRead(["kwinrc", "Desktops", "Id_" + i], ""),
                       name: Sys.cfgRead(["kwinrc", "Desktops", "Name_" + i], "Escritorio " + i) })
        desks = out
        rows = Number(Backend.dbusGet(svc, path, iface, "rows")) || Sys.cfgRead(["kwinrc", "Desktops", "Rows"], 1)
    }
    Component.onCompleted: load()
    Timer { id: later; interval: 400; onTriggered: v.load() }

    Flow {
        width: parent.width
        padding: 14
        spacing: 12
        Repeater {
            model: v.desks
            delegate: Rectangle {
                width: 150; height: 96; radius: 10
                color: Theme.ctl
                border.color: Theme.line
                TextField {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 }
                    text: modelData.name
                    color: Theme.text
                    horizontalAlignment: Text.AlignHCenter
                    background: Rectangle { radius: 6; color: parent.activeFocus ? Theme.card : "transparent" }
                    onEditingFinished: if (text !== modelData.name && modelData.id)
                        Backend.dbusCall(v.svc, v.path, v.iface, "setDesktopName", [modelData.id, text], "ss")
                }
                WindowButton {
                    anchors { right: parent.right; top: parent.top; margins: 4 }
                    size: 24; glyph: "g-trash"
                    visible: v.desks.length > 1 && !!modelData.id
                    onClicked: { Backend.dbusCall(v.svc, v.path, v.iface, "removeDesktop", [modelData.id], "s"); later.start() }
                }
                Label { anchors.centerIn: parent; anchors.verticalCenterOffset: -12; text: index + 1; color: Theme.sub
                        font.pointSize: Qt.application.font.pointSize * 1.6; font.weight: Font.Bold }
            }
        }
        AbstractButton {
            width: 150; height: 96
            hoverEnabled: true
            onClicked: { Backend.dbusCall(v.svc, v.path, v.iface, "createDesktop", [v.desks.length, "Escritorio " + (v.desks.length + 1)], "us"); later.start() }
            background: Rectangle { radius: 10; color: parent.hovered ? Theme.ctl : "transparent"; border.color: Theme.sub; border.width: 1.5 }
            contentItem: Label { text: "+ Añadir"; color: Theme.sub; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
        }
    }
    TextRow {
        width: parent.width
        label: "Filas"
        GSeg {
            pairs: [["1", 1], ["2", 2], ["3", 3], ["4", 4]]
            value: v.rows
            onPicked: r => { Backend.dbusSet(v.svc, v.path, v.iface, "rows", r, "u"); v.rows = r }
        }
    }
}
