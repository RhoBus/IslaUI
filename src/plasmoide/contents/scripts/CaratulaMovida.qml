// La carátula animada que haya junto a la canción (video o GIF), en silencio y en bucle.
import QtQuick
import QtMultimedia

Loader {
    id: movida
    property string fuente: ""
    property bool mover: false
    sourceComponent: fuente === "" ? null : /\.(mp4|webm|mov)$/i.test(fuente) ? video : gif

    Component {
        id: gif
        AnimatedImage { source: movida.fuente; fillMode: Image.PreserveAspectCrop; playing: movida.mover || currentFrame === 0 }
    }
    Component {
        id: video
        VideoOutput {
            id: salida
            fillMode: VideoOutput.PreserveAspectCrop
            MediaPlayer {
                source: movida.fuente
                videoOutput: salida              // sin salida de audio: en silencio
                loops: MediaPlayer.Infinite
                readonly property bool sigue: movida.mover
                onSigueChanged: sigue ? play() : pause()
                onSourceChanged: { play(); if (!sigue) pause() }
                Component.onCompleted: { play(); if (!sigue) pause() }
            }
        }
    }
}
