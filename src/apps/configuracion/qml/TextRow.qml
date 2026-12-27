import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Cristal

// Fila base: icono opcional, título, subtítulo y un control a la derecha.
Item {
    id: row
    property string label
    property string sub
    property string icon
    property bool first: false
    property bool clickable: false
    property bool chevron: false
    default property alias trailing: right.data
    signal clicked()

    implicitHeight: Math.max(46, texts.implicitHeight + 18)

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: 10
        color: Theme.ctl
        visible: row.clickable && ma.containsMouse
    }
    Rectangle {
        visible: !row.first
        height: 1
        color: Theme.line
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: row.icon ? 50 : 14 }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: row.clickable
        hoverEnabled: true
        cursorShape: row.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: row.clicked()
    }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 12
        Image {
            visible: !!row.icon
            source: row.icon ? "image://icon/" + row.icon : ""
            sourceSize: Qt.size(24, 24)
            Layout.preferredWidth: 24; Layout.preferredHeight: 24
            mipmap: true
        }
        Column {
            id: texts
            Layout.fillWidth: true
            spacing: 1
            Label { text: row.label; color: Theme.text; width: parent.width; wrapMode: Text.WordWrap }
            Label {
                visible: !!row.sub
                text: row.sub
                color: Theme.sub
                width: parent.width
                wrapMode: Text.WordWrap
                font.pointSize: Qt.application.font.pointSize * 0.88
            }
        }
        Row { id: right; spacing: 8; Layout.alignment: Qt.AlignVCenter }
        Label { visible: row.chevron; text: "›"; color: Theme.sub; font.pointSize: Qt.application.font.pointSize * 1.5 }
    }
}
