import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Cristal

// Página: cabecera con icono + grupos de filas o componentes propios.
ColumnLayout {
    id: pg
    property string pageId
    property var spec
    property string title
    property string icon
    spacing: 0

    Rectangle {
        Layout.fillWidth: true
        visible: !!pg.spec.desc
        implicitHeight: hero.implicitHeight + 36
        radius: 20
        color: Theme.card
        border.color: Theme.line
        NumberAnimation on opacity { from: 0; to: 1; duration: 280; easing.type: Easing.OutCubic }
        Column {
            id: hero
            anchors.centerIn: parent
            width: parent.width - 48
            spacing: 6
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "image://icon/" + pg.icon
                sourceSize: Qt.size(64, 64)
                width: 64; height: 64; smooth: true; mipmap: true
                NumberAnimation on scale { from: 0.5; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2 }
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: pg.title
                color: Theme.text
                font.pointSize: Qt.application.font.pointSize * 1.6
                font.weight: Font.Bold
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: pg.spec.desc || ""
                color: Theme.sub
                wrapMode: Text.WordWrap
            }
        }
    }

    Repeater {
        model: pg.spec.groups
        delegate: ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: index === 0 && !pg.spec.desc ? 0 : 20
            spacing: 7
            property var g: modelData
            Label {
                visible: !!g.h
                text: g.h || ""
                color: Theme.text
                font.weight: Font.DemiBold
                leftPadding: 6
            }
            Loader {
                Layout.fillWidth: true
                source: g.x ? g.x + ".qml" : "RowsCard.qml"
                onLoaded: if (!g.x) item.rows = g.rows
            }
            Label {
                visible: !!g.f
                text: g.f || ""
                color: Theme.sub
                font.pointSize: Qt.application.font.pointSize * 0.9
                leftPadding: 8
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
            }
        }
    }
}
