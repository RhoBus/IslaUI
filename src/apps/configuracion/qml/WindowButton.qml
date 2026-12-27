import QtQuick
import QtQuick.Controls.Basic
import Cristal

// Botón redondo con icono del tema (minimizar, maximizar, cerrar, atrás…).
AbstractButton {
    id: b
    property string glyph
    property bool danger: false
    property bool plain: false
    property int size: 28
    implicitWidth: size
    implicitHeight: size
    hoverEnabled: true
    opacity: enabled ? 1 : 0.35
    background: Rectangle {
        radius: width / 2
        color: b.danger && b.hovered ? "#e5484d" : (b.hovered ? Theme.ctlHover : (b.plain ? "transparent" : Theme.ctl))
    }
    contentItem: Item {
        Image {
            id: img
            anchors.centerIn: parent
            source: "image://icon/" + b.glyph
            sourceSize: Qt.size(16, 16)
            width: 16; height: 16; mipmap: true
        }
        // respaldo si el tema de iconos no tiene ese glifo
        Label {
            anchors.centerIn: parent
            visible: img.status !== Image.Ready
            color: b.danger && b.hovered ? "white" : Theme.text
            text: ({ "window-minimize": "–", "window-maximize": "▢", "window-restore": "❐", "window-close": "✕",
                     "go-previous": "‹", "go-next": "›", "edit-delete": "✕" })[b.glyph] || "•"
            font.pointSize: b.glyph.indexOf("go-") === 0 ? Qt.application.font.pointSize * 1.5 : Qt.application.font.pointSize
        }
    }
}
