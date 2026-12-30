// Vidrio esmerilado dentro de la app: desenfoca lo que queda detrás (la portada y el fondo).
import QtQuick
import QtQuick.Effects

Item {
    id: vidrio
    property Item escena              // lo que hay detrás
    property rect zona                // qué trozo de la escena tapa este cristal
    property real radio: height / 2
    property bool plano: false        // equipos modestos: cristal pintado, sin desenfoque en vivo
    readonly property bool hay: !plano && GraphicsInfo.api !== GraphicsInfo.Software

    ShaderEffectSource {
        id: trozo
        anchors.fill: parent
        visible: false
        sourceItem: vidrio.hay ? vidrio.escena : null
        sourceRect: vidrio.zona
        // a un tercio de tamaño: el desenfoque sale más amplio y casi gratis
        textureSize: Qt.size(Math.max(1, Math.round(width / 3)), Math.max(1, Math.round(height / 3)))
        smooth: true
        // detrás de un desenfoque no hace falta copiar cada fotograma: 20 veces por segundo basta
        live: false
    }
    Timer {
        interval: 50; repeat: true; triggeredOnStart: true
        running: vidrio.visible && vidrio.hay
        onTriggered: trozo.scheduleUpdate()
    }
    Rectangle { id: forma; anchors.fill: parent; radius: vidrio.radio; visible: false; layer.enabled: true }
    MultiEffect {
        anchors.fill: parent
        visible: vidrio.hay
        source: trozo
        blurEnabled: true; blur: 1; blurMax: 32; saturation: 0.35; autoPaddingEnabled: false
        maskEnabled: true; maskSource: forma; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0
    }
    Rectangle {
        anchors.fill: parent; radius: vidrio.radio
        color: vidrio.hay ? "#4d101012" : "#cc18181c"
        border.width: 1; border.color: "#40ffffff"
    }
}
