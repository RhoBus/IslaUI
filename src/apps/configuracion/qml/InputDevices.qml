import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

// Ratones y touchpads leídos de KWin por D-Bus; los cambios se aplican en vivo
// y se guardan en kcminputrc igual que el módulo de KDE.
Column {
    id: c
    spacing: 14
    property var devs: Backend.inputDevices()

    Label {
        visible: c.devs.length === 0
        text: "No se encontraron ratones ni touchpads (KWin no respondió por D-Bus)."
        color: Theme.sub; leftPadding: 8; width: parent.width; wrapMode: Text.WordWrap
    }
    Repeater {
        model: c.devs
        delegate: Column {
            width: c.width
            spacing: 7
            property var dv: modelData
            function setp(p, key, v) { Backend.setInputProp(dv.sysName, p, key, v) }
            Label { text: (dv.touchpad ? "Touchpad · " : "Ratón · ") + dv.name; color: Theme.text; font.weight: Font.DemiBold; leftPadding: 6; width: parent.width; elide: Text.ElideRight }
            Card {
                width: parent.width
                TextRow {
                    width: parent.width; first: true
                    label: "Velocidad del puntero"
                    Row {
                        spacing: 10
                        GSlider {
                            id: acc; width: 200; from: -1; to: 1; stepSize: 0.05
                            value: Number(dv.pointerAcceleration || 0)
                            onPressedChanged: if (!pressed) setp("pointerAcceleration", "PointerAcceleration", value)
                        }
                        Label { width: 44; text: acc.value.toFixed(2); color: Theme.sub; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
                TextRow {
                    width: parent.width
                    label: "Perfil de aceleración"
                    GSeg {
                        pairs: [["Adaptativo", false], ["Plano", true]]
                        value: !!dv.pointerAccelerationProfileFlat
                        onPicked: v => setp("pointerAccelerationProfileFlat", "PointerAccelerationProfile", v)
                    }
                }
                TextRow {
                    width: parent.width
                    label: "Desplazamiento natural"
                    sub: "El contenido sigue el movimiento de los dedos"
                    GSwitch { checked: !!dv.naturalScroll; onToggled: setp("naturalScroll", "NaturalScroll", checked) }
                }
                TextRow {
                    width: parent.width
                    visible: !dv.touchpad
                    label: "Modo zurdo"
                    GSwitch { checked: !!dv.leftHanded; onToggled: setp("leftHanded", "LeftHanded", checked) }
                }
                TextRow {
                    width: parent.width
                    visible: !!dv.touchpad
                    label: "Tocar para hacer clic"
                    GSwitch { checked: !!dv.tapToClick; onToggled: setp("tapToClick", "TapToClick", checked) }
                }
                TextRow {
                    width: parent.width
                    visible: !!dv.touchpad && !!dv.supportsDisableWhileTyping
                    label: "Desactivar mientras escribes"
                    GSwitch { checked: !!dv.disableWhileTyping; onToggled: setp("disableWhileTyping", "DisableWhileTyping", checked) }
                }
                TextRow {
                    width: parent.width
                    label: "Clic central con ambos botones"
                    GSwitch { checked: !!dv.middleEmulation; onToggled: setp("middleEmulation", "MiddleButtonEmulation", checked) }
                }
            }
        }
    }
    Card {
        width: parent.width
        TextRow {
            width: parent.width; first: true
            label: "Gestos, botones extra y tabletas"
            clickable: true; chevron: true
            onClicked: Sys.openKcm("kcm_touchpad", "Touchpad")
        }
    }
}
