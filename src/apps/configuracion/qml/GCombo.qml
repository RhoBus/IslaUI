import QtQuick
import QtQuick.Controls.Basic
import Cristal

// Menú desplegable. pairs = [[texto, valor], ...]
ComboBox {
    id: c
    property var pairs: []
    property var value
    signal picked(var v)

    model: pairs.map(p => p[0])
    currentIndex: pairs.findIndex(p => String(p[1]) === String(value))
    onActivated: i => { value = pairs[i][1]; picked(pairs[i][1]) }

    implicitWidth: Math.min(260, Math.max(150, contentItem.implicitWidth + 44))
    implicitHeight: 32
    font: Qt.application.font

    background: Rectangle {
        radius: height / 2
        color: c.hovered ? Theme.ctlHover : Theme.ctl
        border.color: c.visualFocus ? Theme.accent : Theme.line
    }
    contentItem: Label {
        leftPadding: 12
        rightPadding: 28
        text: c.displayText
        color: Theme.text
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Label {
        x: c.width - width - 10
        anchors.verticalCenter: parent.verticalCenter
        text: "⌄"
        color: Theme.sub
        font.pointSize: Qt.application.font.pointSize * 1.1
    }
    delegate: ItemDelegate {
        width: c.popup.width - 12
        x: 6
        height: 32
        highlighted: c.highlightedIndex === index
        contentItem: Label {
            text: modelData
            color: highlighted ? Theme.onAccent : Theme.text
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
            font.weight: index === c.currentIndex ? Font.DemiBold : Font.Normal
        }
        background: Rectangle { radius: 6; color: highlighted ? Theme.accent : "transparent" }
    }
    popup: Popup {
        y: c.height + 4
        width: Math.max(c.width, 220)
        implicitHeight: Math.min(contentItem.implicitHeight + 12, 360)
        padding: 6
        transformOrigin: Popup.Top
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 140 }
            NumberAnimation { property: "scale"; from: 0.9; to: 1; duration: 240; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.222, 0.12, 0.422, 0.173, 0.688, 0.227, 0.909, 0.28, 1.006, 0.347, 1.128, 0.413, 1.1, 0.48, 1.07, 0.56, 1.034, 0.64, 1, 0.72, 0.993, 0.813, 0.986, 0.907, 1, 1, 1] }
        }
        exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 100 } }
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: c.popup.visible ? c.delegateModel : null
            currentIndex: c.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator {}
        }
        background: Rectangle {
            radius: 12
            color: Theme.popup
            border.color: Theme.line
        }
    }
}
