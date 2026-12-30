import QtQuick
import Cristal

// Tarjeta de cristal: al abrir la página entra deslizándose, una detrás de otra.
Rectangle {
    id: card
    default property alias content: col.data
    property alias spacing: col.spacing
    property bool anima: true
    property real entra: 1
    radius: 20
    color: Theme.card
    border.color: Theme.line
    implicitHeight: col.implicitHeight
    opacity: entra
    transform: Translate { y: (1 - card.entra) * 22 }
    Column {
        id: col
        width: parent.width
    }
    SequentialAnimation {
        id: llega
        PauseAnimation { id: espera }
        NumberAnimation { target: card; property: "entra"; to: 1; duration: 340; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.32, 0.72, 0, 1, 1, 1] }
    }
    Component.onCompleted: {
        if (!anima || Date.now() - Theme.pageStart > 600) return
        entra = 0
        Qt.callLater(function () {
            // las de arriba entran primero
            espera.duration = 30 + Math.max(0, Math.min(600, card.mapToItem(null, 0, 0).y - 80)) * 0.45
            llega.start()
        })
    }
}
