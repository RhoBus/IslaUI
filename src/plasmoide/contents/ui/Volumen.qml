// El volumen directo de Plasma: avisa al instante de cada cambio, sin lanzar un programa para preguntarlo.
// Se carga con un Loader: si este módulo no está o cambió, la isla sigue preguntando como antes.
import QtQuick
import org.kde.plasma.private.volume

Item {
    id: v
    readonly property var sink: PreferredDevice.sink
    readonly property bool listo: !!sink
    readonly property real volume: sink ? Math.min(1, sink.volume / PulseAudio.NormalVolume) : -1
    readonly property bool muted: sink ? sink.muted : false
    signal cambio()
    // volumen y silencio pueden llegar juntos: se avisa una sola vez
    onVolumeChanged: Qt.callLater(v.cambio)
    onMutedChanged: Qt.callLater(v.cambio)
    function poner(x) {
        if (!sink) return
        sink.muted = false
        sink.volume = Math.round(Math.max(0, Math.min(1, x)) * PulseAudio.NormalVolume)
    }
}
