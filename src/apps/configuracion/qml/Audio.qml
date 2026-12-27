import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

// Audio de PipeWire mediante pactl (pipewire-pulseaudio).
Column {
    id: a
    spacing: 14
    property bool raise: Sys.cfgRead(["plasmaparc", "General", "RaiseMaximumVolume"], false)

    function list(kind) {
        try { return JSON.parse(Backend.run("pactl", ["--format=json", "list", kind])) } catch (e) { return [] }
    }
    function pct(dev) {
        var v = dev && dev.volume ? Object.keys(dev.volume).map(k => parseInt(dev.volume[k].value_percent)) : [0]
        return v.length ? Math.round(v.reduce((x, y) => x + y, 0) / v.length) : 0
    }
    property var sinks: list("sinks")
    property var sources: list("sources").filter(s => !/\.monitor$/.test(s.name))
    property string defSink: Backend.run("pactl", ["get-default-sink"]).trim()
    property string defSource: Backend.run("pactl", ["get-default-source"]).trim()
    property var sink: sinks.find(s => s.name === defSink) || sinks[0]
    property var source: sources.find(s => s.name === defSource) || sources[0]

    function reload() { sinks = list("sinks"); sources = list("sources").filter(s => !/\.monitor$/.test(s.name))
                        defSink = Backend.run("pactl", ["get-default-sink"]).trim(); defSource = Backend.run("pactl", ["get-default-source"]).trim() }

    Label { text: "Salida"; color: Theme.text; font.weight: Font.DemiBold; leftPadding: 6 }
    Card {
        width: parent.width
        TextRow {
            width: parent.width; first: true
            label: "Dispositivo"
            GCombo {
                pairs: a.sinks.map(s => [s.description, s.name])
                value: a.defSink
                onPicked: v => { Backend.run("pactl", ["set-default-sink", v]); a.reload() }
            }
        }
        TextRow {
            width: parent.width
            label: "Volumen"
            Row {
                spacing: 10
                WindowButton {
                    glyph: a.sink && a.sink.mute ? "g-mute" : "g-volume"; plain: true
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: { Backend.run("pactl", ["set-sink-mute", "@DEFAULT_SINK@", "toggle"]); a.reload() }
                }
                GSlider {
                    id: vol; width: 200; from: 0; to: a.raise ? 150 : 100; stepSize: 1
                    value: a.pct(a.sink)
                    onMoved: Backend.runAsync("pactl", ["set-sink-volume", "@DEFAULT_SINK@", Math.round(value) + "%"])
                }
                Label { width: 44; text: Math.round(vol.value) + " %"; color: Theme.sub; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        TextRow {
            width: parent.width
            label: "Probar los altavoces"
            GButton { text: "Reproducir sonido"; onClicked: Backend.runAsync("pw-play", ["/usr/share/sounds/freedesktop/stereo/audio-volume-change.oga"]) }
        }
    }

    Label { text: "Entrada"; color: Theme.text; font.weight: Font.DemiBold; leftPadding: 6 }
    Card {
        width: parent.width
        TextRow {
            width: parent.width; first: true
            label: "Micrófono"
            GCombo {
                pairs: a.sources.map(s => [s.description, s.name])
                value: a.defSource
                onPicked: v => { Backend.run("pactl", ["set-default-source", v]); a.reload() }
            }
        }
        TextRow {
            width: parent.width
            label: "Volumen de entrada"
            Row {
                spacing: 10
                WindowButton {
                    glyph: a.source && a.source.mute ? "g-mic-off" : "g-mic"; plain: true
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: { Backend.run("pactl", ["set-source-mute", "@DEFAULT_SOURCE@", "toggle"]); a.reload() }
                }
                GSlider {
                    id: mic; width: 200; from: 0; to: 100; stepSize: 1
                    value: a.pct(a.source)
                    onMoved: Backend.runAsync("pactl", ["set-source-volume", "@DEFAULT_SOURCE@", Math.round(value) + "%"])
                }
                Label { width: 44; text: Math.round(mic.value) + " %"; color: Theme.sub; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
