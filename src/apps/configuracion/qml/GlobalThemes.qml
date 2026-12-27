import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

// Temas globales instalados, con su vista previa real.
Card {
    id: c
    property var themes: Backend.lookAndFeels()
    property string cur: Sys.cfgRead(["kdeglobals", "KDE", "LookAndFeelPackage"], "org.kde.breeze.desktop")
    Label {
        visible: c.themes.length === 0
        width: parent.width; padding: 16
        text: "No se encontraron temas globales instalados"
        color: Theme.sub
    }
    Flow {
        visible: c.themes.length > 0
        width: parent.width
        padding: 14
        spacing: 14
        Repeater {
            model: c.themes
            delegate: AbstractButton {
                id: t
                width: 150; height: 124
                hoverEnabled: true
                onClicked: {
                    c.cur = modelData.id
                    Backend.runAsync("plasma-apply-lookandfeel", ["-a", modelData.id])
                }
                contentItem: Column {
                    spacing: 6
                    Rectangle {
                        width: 150; height: 92; radius: 10
                        color: Theme.ctl
                        border.width: c.cur === modelData.id ? 3 : 1
                        border.color: c.cur === modelData.id ? Theme.accent : Theme.line
                        Image {
                            anchors.fill: parent; anchors.margins: 4
                            source: modelData.preview ? "file://" + modelData.preview : ""
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            sourceSize: Qt.size(300, 180)
                        }
                    }
                    Label {
                        width: 150
                        text: modelData.name
                        color: Theme.text
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        font.weight: c.cur === modelData.id ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }
    }
}
