// El brillo directo de Plasma: avisa al instante de cada cambio, como el volumen.
// Se carga con un Loader: si este módulo no está o cambió, la isla sigue preguntando como antes.
import QtQuick
import QtQml.Models
import org.kde.plasma.private.brightnesscontrolplugin

Item {
    id: b
    property var pantallas: []                 // las pantallas con brillo, en el orden de Plasma
    readonly property var principal: pantallas.find(p => p.isInternal) || pantallas[0] || null
    readonly property bool listo: !!principal && principal.maxBrightness > 0
    readonly property real value: listo ? Math.max(0, Math.min(1, principal.brightness / principal.maxBrightness)) : -1
    signal cambio()
    onValueChanged: Qt.callLater(b.cambio)

    ScreenBrightnessControl { id: control }
    Instantiator {
        model: control.displays
        delegate: QtObject {
            required property int brightness
            required property int maxBrightness
            required property bool isInternal
        }
        onObjectAdded: (i, o) => { var l = b.pantallas.slice(); l.splice(i, 0, o); b.pantallas = l }
        onObjectRemoved: (i, o) => b.pantallas = b.pantallas.filter(p => p !== o)
    }
}
