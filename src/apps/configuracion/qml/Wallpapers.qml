import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import Cristal
import CristalBackend

// Fondos instalados (paquetes de Plasma y /usr/share/backgrounds de Fedora).
Column {
    id: w
    spacing: 14
    property var list: Backend.wallpapers()
    property string cur: Backend.currentWallpaper()
    property bool lock: Sys.cfgRead(["cristalsettingsrc", "General", "lockToo"], true)

    function applyWp(p) {
        cur = p
        Backend.runAsync("plasma-apply-wallpaperimage", [p])
        if (lock) {
            var img = p
            // para paquetes, la pantalla de bloqueo usa la imagen más grande
            Backend.setLockWallpaper(img)
        }
    }

    Card {
        width: parent.width
        Flow {
            width: parent.width
            padding: 14
            spacing: 12
            Repeater {
                model: w.list
                delegate: AbstractButton {
                    width: 132; height: 98
                    hoverEnabled: true
                    onClicked: w.applyWp(modelData.path)
                    ToolTip.visible: hovered
                    ToolTip.text: modelData.name
                    ToolTip.delay: 600
                    property bool on: w.cur === modelData.path || w.cur.indexOf(modelData.path + "/") === 0
                    contentItem: Column {
                        spacing: 4
                        Rectangle {
                            width: 132; height: 76; radius: 9
                            color: Theme.ctl
                            border.width: parent.parent.on ? 3 : 1
                            border.color: parent.parent.on ? Theme.accent : Theme.line
                            Image {
                                anchors.fill: parent; anchors.margins: 3
                                source: "file://" + modelData.thumb
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize: Qt.size(264, 152)
                            }
                        }
                        Label {
                            width: 132; text: modelData.name; color: Theme.sub
                            horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                            font.pointSize: Qt.application.font.pointSize * 0.85
                        }
                    }
                }
            }
        }
    }

    Card {
        width: parent.width
        TextRow {
            width: parent.width; first: true
            label: "Usar también en la pantalla de bloqueo"
            GSwitch {
                checked: w.lock
                onToggled: { w.lock = checked; Backend.writeConfig("cristalsettingsrc", ["General"], "lockToo", checked) }
            }
        }
        TextRow {
            width: parent.width
            label: "Imagen propia"
            sub: "PNG, JPG, WebP, JPEG XL o AVIF"
            GButton { text: "Elegir imagen…"; onClicked: picker.open() }
        }
        TextRow {
            width: parent.width
            label: "Pase de diapositivas, color plano e imagen del día"
            sub: "Clic derecho en el escritorio → Configurar escritorio y fondo"
        }
    }

    FileDialog {
        id: picker
        title: "Elegir fondo de pantalla"
        nameFilters: ["Imágenes (*.png *.jpg *.jpeg *.webp *.jxl *.avif)"]
        onAccepted: w.applyWp(decodeURIComponent(String(selectedFile).replace("file://", "")))
    }
}
