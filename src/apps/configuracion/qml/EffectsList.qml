import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Cristal
import CristalBackend

// Todos los efectos de KWin instalados, agrupados por categoría como en el
// módulo de KDE. Los grupos exclusivos (minimizar, abrir/cerrar, cambio de
// escritorio…) se comportan como una sola elección.
Column {
    id: fx
    spacing: 12
    property var all: Backend.kwinEffects()
    property string q: filter.text.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase().trim()

    readonly property var catNames: ({
        "Accessibility": "Accesibilidad", "Appearance": "Aspecto visual", "Focus": "Foco",
        "Show Desktop Animation": "Animación de mostrar el escritorio", "Tools": "Herramientas",
        "Virtual Desktop Switching Animation": "Animación al cambiar de escritorio",
        "Window Management": "Gestión de ventanas", "Window Open/Close Animation": "Animación al abrir y cerrar ventanas",
        "Candy": "Decorativos", "": "Otros"
    })
    readonly property var order: ["Accessibility", "Appearance", "Focus", "Show Desktop Animation", "Tools",
                                  "Virtual Desktop Switching Animation", "Window Management", "Window Open/Close Animation"]

    function norm(t) { return String(t || "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase() }
    property var groups: {
        var by = {}
        all.forEach(function (e) {
            if (q && norm(e.name + " " + e.desc + " " + e.id).indexOf(q) < 0) return
            ;(by[e.category] = by[e.category] || []).push(e)
        })
        var keys = Object.keys(by).sort((a, b) => {
            var ia = order.indexOf(a), ib = order.indexOf(b)
            return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib) || a.localeCompare(b)
        })
        return keys.map(k => ({ cat: k, items: by[k].sort((a, b) => a.name.localeCompare(b.name)) }))
    }

    function supported(id) {
        var r = Backend.dbusCall("org.kde.KWin", "/Effects", "org.kde.kwin.Effects", "isEffectSupported", [id], "s")
        return r === undefined || r === null || r === true
    }
    function resetAll() {
        all.forEach(function (e) {
            Backend.deleteConfig("kwinrc", ["Plugins"], e.id + "Enabled")
            if (e.enabled !== e.def) Backend.setEffect(e.id, e.def)
            Backend.deleteConfig("kwinrc", ["Plugins"], e.id + "Enabled")
            e.enabled = e.def
        })
        Backend.kwinReconfigure()
        all = all.slice()
    }

    function toggle(e, on) {
        if (on && e.exclusive) {
            all.forEach(o => { if (o !== e && o.exclusive === e.exclusive && o.enabled) { Backend.setEffect(o.id, false); o.enabled = false } })
        }
        Backend.setEffect(e.id, on)
        e.enabled = on
        all = all.slice()   // refrescar los interruptores del grupo exclusivo
    }

    // Buscador de efectos
    Rectangle {
        width: parent.width; height: 36; radius: 10
        color: Theme.card; border.color: filter.activeFocus ? Theme.accent : Theme.line
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 8
            Image { source: "image://icon/g-search"; sourceSize: Qt.size(16, 16); Layout.preferredWidth: 16; Layout.preferredHeight: 16; mipmap: true }
            TextField {
                id: filter
                Layout.fillWidth: true
                placeholderText: "Buscar entre " + fx.all.length + " efectos"
                placeholderTextColor: Theme.sub
                color: Theme.text; background: null; leftPadding: 0
            }
        }
    }

    Label {
        visible: fx.all.length === 0
        width: parent.width; wrapMode: Text.WordWrap; leftPadding: 8
        text: "No se pudo leer la lista de efectos de KWin."
        color: Theme.sub
    }

    Repeater {
        model: fx.groups
        delegate: Column {
            width: fx.width
            spacing: 7
            property var grp: modelData
            Label { text: fx.catNames[grp.cat] || grp.cat; color: Theme.text; font.weight: Font.DemiBold; leftPadding: 6; topPadding: 6 }
            Card {
                width: parent.width
                Repeater {
                    model: grp.items
                    delegate: TextRow {
                        width: parent.width
                        first: index === 0
                        property bool ok: fx.supported(modelData.id)
                        label: modelData.name
                        sub: modelData.desc + (modelData.exclusive ? "  · Solo uno a la vez" : "")
                             + (ok ? "" : "  · No compatible con tu hardware")
                        opacity: ok ? 1 : 0.55
                        WindowButton {
                            visible: !!modelData.video
                            glyph: "g-play"
                            plain: true
                            ToolTip.visible: hovered; ToolTip.text: "Ver demostración"; ToolTip.delay: 500
                            onClicked: Qt.openUrlExternally(modelData.video)
                        }
                        WindowButton {
                            visible: !!modelData.config
                            glyph: "g-comportamiento"
                            plain: true
                            ToolTip.visible: hovered; ToolTip.text: "Configurar"; ToolTip.delay: 500
                            onClicked: Backend.openEffectConfig(modelData.id, modelData.config, modelData.name)
                        }
                        GSwitch {
                            checked: modelData.enabled
                            onToggled: fx.toggle(modelData, checked)
                        }
                    }
                }
            }
        }
    }

    Card {
        width: parent.width
        visible: fx.all.length > 0
        TextRow {
            width: parent.width; first: true
            label: "Restablecer todos los efectos"
            sub: "Vuelve a activar o desactivar cada efecto como viene en Plasma"
            GButton { text: "Predeterminados"; onClicked: confirm.open() }
        }
    }
    Popup {
        id: confirm
        x: (fx.width - width) / 2
        y: 40
        modal: true; width: 360; padding: 20
        background: Rectangle { radius: 16; color: Theme.popup; border.color: Theme.line }
        contentItem: Column {
            spacing: 12
            width: confirm.availableWidth
            Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.text; font.weight: Font.Bold
                    text: "¿Restablecer todos los efectos a como vienen en Plasma?" }
            Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.sub
                    text: "Los efectos de terceros que activaste, como Better Blur DX, se desactivarán si vienen apagados por defecto." }
            Row {
                anchors.right: parent.right; spacing: 8
                GButton { text: "Cancelar"; onClicked: confirm.close() }
                GButton { text: "Restablecer"; primary: true; onClicked: { fx.resetAll(); confirm.close() } }
            }
        }
    }
}
