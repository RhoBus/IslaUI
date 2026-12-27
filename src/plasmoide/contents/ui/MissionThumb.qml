// Miniatura en vivo de una ventana (PipeWire). En archivo aparte: si faltara el módulo,
// Mission Control sigue funcionando con el icono de la app.
import QtQuick
import org.kde.pipewire as PipeWire
import org.kde.taskmanager as TaskManager

Item {
    id: thumb
    property string winId: ""
    readonly property bool ready: source.visible
    TaskManager.ScreencastingRequest { id: cast; uuid: thumb.winId }
    PipeWire.PipeWireSourceItem {
        id: source
        anchors.fill: parent
        visible: cast.nodeId > 0
        nodeId: cast.nodeId
    }
}
