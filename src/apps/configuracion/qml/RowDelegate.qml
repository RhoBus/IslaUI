import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Cristal

// Dibuja una fila descrita en Pages.js y la conecta con Sys.get/Sys.set.
TextRow {
    id: d
    property var r
    label: r.l
    sub: r.s || ""
    clickable: r.t === "link"
    chevron: r.t === "link"
    onClicked: Sys.openKcm(r.kcm, r.l)

    Loader {
        id: ctl
        sourceComponent: ({ "switch": swC, "combo": cbC, "slider": slC, "seg": sgC, "keys": kyC,
                            "action": acC, "accent": accC })[d.r.t] || null
    }

    function opts() {
        var o = d.r.opts ? d.r.opts.slice() : (d.r.optsFrom ? Sys.options(d.r).slice() : [])
        return o
    }

    Component {
        id: swC
        GSwitch {
            checked: !!Sys.get(d.r)
            onToggled: Sys.set(d.r, checked)
        }
    }
    Component {
        id: cbC
        GCombo {
            property var cur: Sys.get(d.r)
            pairs: {
                var o = d.opts()
                if (cur !== undefined && cur !== "" && !o.some(p => String(p[1]) === String(cur)))
                    o.push([String(cur), cur])
                return o
            }
            value: cur
            onPicked: v => Sys.set(d.r, v)
        }
    }
    Component {
        id: sgC
        GSeg {
            pairs: d.opts()
            value: Sys.get(d.r)
            onPicked: v => Sys.set(d.r, v)
        }
    }
    Component {
        id: slC
        Row {
            spacing: 10
            GSlider {
                id: s
                width: 220
                from: d.r.min; to: d.r.max; stepSize: d.r.step
                value: Number(Sys.get(d.r))
                onMoved: lbl.text = d.fmt(value)
                onPressedChanged: if (!pressed) Sys.set(d.r, value)
            }
            Label {
                id: lbl
                width: 64
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                color: Theme.sub
                text: d.fmt(s.value)
            }
        }
    }
    function fmt(v) {
        var x = v * (d.r.mul || 1)
        return (Math.round(x * 10) / 10) + (d.r.unit || "")
    }
    Component {
        id: kyC
        Row {
            spacing: 6
            property var keys: Sys.shortcut(d.r.cfg)
            Label { visible: keys.length === 0; text: "Sin asignar"; color: Theme.sub }
            Repeater {
                model: keys
                delegate: Row {
                    spacing: 6
                    Label { visible: index > 0; text: "o"; color: Theme.sub; anchors.verticalCenter: parent.verticalCenter }
                    Repeater {
                        model: modelData.split("+")
                        delegate: Rectangle {
                            implicitWidth: kl.implicitWidth + 14; implicitHeight: 24; radius: 6
                            color: Theme.ctl
                            border.color: Theme.line
                            Label { id: kl; anchors.centerIn: parent; text: modelData; color: Theme.text
                                    font.pointSize: Qt.application.font.pointSize * 0.9 }
                        }
                    }
                }
            }
        }
    }
    Component {
        id: acC
        GButton { text: d.r.btn; onClicked: Backend.launch(d.r.cmd[0], d.r.cmd[1]) }
    }
    Component {
        id: accC
        Row {
            spacing: 8
            property string cur: {
                var c = String(Sys.cfgRead(["kdeglobals", "General", "AccentColor"], "")).split(",")
                return c.length >= 3 ? Qt.rgba(c[0] / 255, c[1] / 255, c[2] / 255, 1).toString() : ""
            }
            Repeater {
                // paleta de acentos de Brisa
                model: ["#3daee9", "#9b59b6", "#e93d58", "#e9643a", "#e8cb2d", "#3dd425", "#00d3b8", "#2980b9", "#7f8c8d"]
                delegate: Rectangle {
                    width: 22; height: 22; radius: 11
                    color: modelData
                    border.width: parent.cur.toLowerCase() === modelData ? 3 : 1
                    border.color: parent.cur.toLowerCase() === modelData ? Theme.text : Qt.rgba(0, 0, 0, 0.2)
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            parent.parent.cur = modelData
                            Backend.runAsync("plasma-apply-colorscheme", ["--accent-color", modelData])
                        }
                    }
                }
            }
        }
    }
}
