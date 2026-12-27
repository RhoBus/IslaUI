// El mismo movimiento del centro de control para los demás paneles de la barra:
// salen del icono con un pequeño rebote, pieza por pieza, y se recogen hacia él al cerrar
import QtQuick

Item {
    id: cs
    property bool on: false
    property real clock: 0       // ms desde que se abrió
    property real shut: 1        // 0 = abierto, 1 = recogido
    visible: false
    NumberAnimation { id: csIn; target: cs; property: "clock"; from: -40; to: 900; duration: 940 }
    NumberAnimation { id: csOut; target: cs; property: "shut"; to: 1; duration: 190 }
    function sync() {
        if (on) { csOut.stop(); shut = 0; csIn.restart() }
        else { csIn.stop(); csOut.restart() }
    }
    onOnChanged: sync()
    Component.onCompleted: if (on) sync()

    function reveal(delay) {
        var x = Math.max(0, Math.min(1, (clock - delay) / 440)) - 1
        var out = 1 + 1.9 * x * x * x + 0.9 * x * x
        return out * (1 - shut * shut * shut)
    }
    function fade(v) { return Math.max(0, Math.min(1, v * 1.5)) }
    // para la tarjeta entera; el rebote se recorta para que no se salga de su ventana
    readonly property real card: reveal(0)
    readonly property real size: 0.45 + 0.55 * (card > 1 ? 1 + (card - 1) * 0.35 : card)
    readonly property real alpha: fade(card) * (1 - shut * shut)
}
