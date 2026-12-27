// El reproductor del visor de Fotos de Isla. Va aparte para que la app siga abriendo aunque falte QtMultimedia.
import QtQuick
import QtMultimedia

Item {
    id: view
    property url source
    property bool muted: false
    readonly property bool playing: player.playbackState === MediaPlayer.PlayingState
    readonly property int position: player.position
    readonly property int duration: player.duration
    readonly property string error: player.error === MediaPlayer.NoError ? "" : (player.errorString || "No se pudo reproducir")
    readonly property bool started: player.position > 0 || playing
    signal finished()

    function toggle() {
        if (playing) { player.pause(); return }
        if (player.mediaStatus === MediaPlayer.EndOfMedia) player.position = 0
        player.play()
    }
    function seek(f) { if (player.duration > 0) player.position = Math.max(0, Math.min(1, f)) * player.duration }

    MediaPlayer {
        id: player
        source: view.source
        videoOutput: screen
        audioOutput: AudioOutput { muted: view.muted }
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.EndOfMedia) view.finished()
    }
    VideoOutput { id: screen; anchors.fill: parent; visible: view.started }
    onSourceChanged: if (String(source) !== "") Qt.callLater(player.play)
}
