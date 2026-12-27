import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

// Pantallas con kscreen-doctor: disposición, resolución, frecuencia, escala,
// rotación, VRR, HDR y brillo.
Column {
    id: d
    spacing: 14
    property var cfg: Backend.displays()
    property var outs: (cfg.outputs || []).filter(o => o.connected !== false && o.enabled !== false)
    property int sel: 0
    property var o: outs.length ? outs[Math.min(sel, outs.length - 1)] : null
    property int act: -1
    property string err: cfg.error || ""

    function reload() { var s = sel; cfg = Backend.displays(); sel = s }
    function doctor(arg) { act = Backend.runAsync("kscreen-doctor", ["output." + o.name + "." + arg]) }
    Connections {
        target: Backend
        function onProcessFinished(id, code, out) {
            if (id !== d.act) return
            if (code !== 0) d.err = out.trim()
            else { d.err = ""; d.reload() }
        }
    }
    function modeOf(out) { return (out.modes || []).find(m => String(m.id) === String(out.currentModeId)) || null }
    function sizeKey(m) { return m.size.width + "×" + m.size.height }

    // Disposición de monitores a escala
    Card {
        width: parent.width
        Item {
            id: stage
            width: parent.width; height: 170
            property var box: {
                var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9
                d.outs.forEach(function (o) {
                    var w = o.size ? o.size.width / (o.scale || 1) : 1920, h = o.size ? o.size.height / (o.scale || 1) : 1080
                    var rot = o.rotation === 2 || o.rotation === 8
                    if (rot) { var t = w; w = h; h = t }
                    x0 = Math.min(x0, o.pos.x); y0 = Math.min(y0, o.pos.y)
                    x1 = Math.max(x1, o.pos.x + w); y1 = Math.max(y1, o.pos.y + h)
                })
                return { x: x0, y: y0, w: x1 - x0, h: y1 - y0 }
            }
            property real k: d.outs.length ? Math.min((width - 60) / box.w, (height - 40) / box.h) : 1
            Repeater {
                model: d.outs
                delegate: Rectangle {
                    property real lw: (modelData.size ? modelData.size.width / (modelData.scale || 1) : 1920)
                    property real lh: (modelData.size ? modelData.size.height / (modelData.scale || 1) : 1080)
                    property bool rot: modelData.rotation === 2 || modelData.rotation === 8
                    x: (stage.width - stage.box.w * stage.k) / 2 + (modelData.pos.x - stage.box.x) * stage.k
                    y: (stage.height - stage.box.h * stage.k) / 2 + (modelData.pos.y - stage.box.y) * stage.k
                    width: (rot ? lh : lw) * stage.k - 6
                    height: (rot ? lw : lh) * stage.k - 6
                    radius: 8
                    color: Theme.dark ? "#2a2f38" : "#dfe6ef"
                    border.width: index === d.sel ? 3 : 1
                    border.color: index === d.sel ? Theme.accent : Theme.line
                    Label {
                        anchors.centerIn: parent
                        text: (index + 1) + "\n" + modelData.name
                        horizontalAlignment: Text.AlignHCenter
                        color: Theme.text; font.weight: Font.DemiBold
                    }
                    MouseArea { anchors.fill: parent; onClicked: d.sel = index }
                }
            }
            Label {
                visible: d.outs.length === 0
                anchors.centerIn: parent
                text: d.err || "No se encontraron pantallas"
                color: Theme.sub
            }
        }
    }

    Label { visible: !!d.err && d.outs.length > 0; text: d.err; color: "#e5484d"; width: parent.width; wrapMode: Text.WordWrap; leftPadding: 8 }

    Label {
        visible: !!d.o
        text: d.o ? (d.o.name + (d.o.type ? "" : "")) : ""
        color: Theme.text; font.weight: Font.DemiBold; leftPadding: 6
    }
    Card {
        width: parent.width
        visible: !!d.o
        TextRow {
            width: parent.width; first: true
            label: "Resolución"
            GCombo {
                property var sizes: {
                    if (!d.o) return []
                    var seen = {}, out = []
                    ;(d.o.modes || []).slice().sort((a, b) => b.size.width * b.size.height - a.size.width * a.size.height)
                        .forEach(function (m) { var k = d.sizeKey(m); if (!seen[k]) { seen[k] = 1; out.push([k, k]) } })
                    return out
                }
                pairs: sizes
                value: d.o && d.modeOf(d.o) ? d.sizeKey(d.modeOf(d.o)) : ""
                onPicked: v => {
                    var best = (d.o.modes || []).filter(m => d.sizeKey(m) === v).sort((a, b) => b.refreshRate - a.refreshRate)[0]
                    if (best) d.doctor("mode." + best.id)
                }
            }
        }
        TextRow {
            width: parent.width
            label: "Frecuencia de actualización"
            GCombo {
                property var cur: d.o ? d.modeOf(d.o) : null
                pairs: !cur ? [] : (d.o.modes || []).filter(m => d.sizeKey(m) === d.sizeKey(cur))
                    .sort((a, b) => b.refreshRate - a.refreshRate).map(m => [m.refreshRate.toFixed(2).replace(/\.?0+$/, "") + " Hz", m.id])
                value: cur ? cur.id : ""
                onPicked: v => d.doctor("mode." + v)
            }
        }
        TextRow {
            width: parent.width
            label: "Escala"
            Row {
                spacing: 10
                GSlider {
                    id: sc
                    width: 200
                    from: 0.5; to: 3; stepSize: 0.05
                    value: d.o ? d.o.scale : 1
                    onPressedChanged: if (!pressed) d.doctor("scale." + value.toFixed(2))
                }
                Label { width: 50; text: Math.round(sc.value * 100) + " %"; color: Theme.sub; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        TextRow {
            width: parent.width
            label: "Orientación"
            GSeg {
                pairs: [["Normal", 1], ["Izquierda", 2], ["Invertida", 4], ["Derecha", 8]]
                value: d.o ? d.o.rotation : 1
                onPicked: v => d.doctor("rotation." + ({ 1: "none", 2: "left", 4: "inverted", 8: "right" })[v])
            }
        }
        TextRow {
            width: parent.width
            label: "Sincronización adaptativa (VRR)"
            GCombo {
                pairs: [["Automática", 2], ["Siempre", 1], ["Nunca", 0]]
                value: d.o && d.o.vrrPolicy !== undefined ? d.o.vrrPolicy : 2
                onPicked: v => d.doctor("vrrpolicy." + ({ 0: "never", 1: "always", 2: "automatic" })[v])
            }
        }
        TextRow {
            width: parent.width
            visible: !!d.o && d.o.hdr !== undefined
            label: "Alto rango dinámico (HDR)"
            sub: "Requiere una pantalla compatible"
            GSwitch { checked: !!(d.o && d.o.hdr); onToggled: d.doctor("hdr." + (checked ? "enable" : "disable")) }
        }
        TextRow {
            width: parent.width
            visible: !!d.o && d.o.brightness !== undefined
            label: "Brillo"
            Row {
                spacing: 10
                GSlider {
                    id: br
                    width: 200; from: 0; to: 100; stepSize: 1
                    value: d.o && d.o.brightness !== undefined ? (d.o.brightness <= 1 ? d.o.brightness * 100 : d.o.brightness) : 100
                    onPressedChanged: if (!pressed) d.doctor("brightness." + Math.round(value))
                }
                Label { width: 50; text: Math.round(br.value) + " %"; color: Theme.sub; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        TextRow {
            width: parent.width
            label: "Perfil de color, posición y más"
            clickable: true; chevron: true
            onClicked: Sys.openKcm("kcm_kscreen", "Pantallas")
        }
    }
}
