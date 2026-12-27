import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

// Actividades mediante org.kde.ActivityManager.
Card {
    id: a
    readonly property string svc: "org.kde.ActivityManager"
    readonly property string path: "/ActivityManager/Activities"
    readonly property string iface: "org.kde.ActivityManager.Activities"
    property var list: []
    property string cur: ""
    function call(m, args, sig) { return Backend.dbusCall(svc, path, iface, m, args || [], sig || "") }
    function load() {
        cur = call("CurrentActivity") || ""
        list = (call("ListActivities") || []).map(id => ({ id: id, name: call("ActivityName", [id], "s"), icon: call("ActivityIcon", [id], "s") }))
    }
    Component.onCompleted: load()

    TextRow { visible: a.list.length === 0; width: parent.width; first: true; label: "El gestor de actividades no respondió" }
    Repeater {
        model: a.list
        delegate: TextRow {
            width: parent.width; first: index === 0
            icon: "c-actividades"
            label: modelData.name
            sub: modelData.id === a.cur ? "Actividad actual" : ""
            clickable: modelData.id !== a.cur
            onClicked: { a.call("SetCurrentActivity", [modelData.id], "s"); a.load() }
            WindowButton {
                visible: a.list.length > 1 && modelData.id !== a.cur
                glyph: "g-trash"
                onClicked: { a.call("RemoveActivity", [modelData.id], "s"); a.load() }
            }
        }
    }
    TextRow {
        width: parent.width
        label: "Nueva actividad"
        TextField {
            id: nm
            width: 180
            placeholderText: "Nombre"
            color: Theme.text
            background: Rectangle { radius: 8; color: Theme.ctl; border.color: nm.activeFocus ? Theme.accent : Theme.line }
        }
        GButton { text: "Crear"; primary: true; enabled: nm.text.trim().length > 0
                  onClicked: { a.call("AddActivity", [nm.text.trim()], "s"); nm.text = ""; a.load() } }
    }
}
