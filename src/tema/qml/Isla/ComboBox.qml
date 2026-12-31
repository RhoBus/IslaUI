import QtQuick
import QtQuick.Window
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.ComboBox {
    id: c
    implicitWidth: Math.max(implicitBackgroundWidth, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight, implicitContentHeight + topPadding + bottomPadding)
    leftPadding: 12; rightPadding: 30; topPadding: 6; bottomPadding: 6
    opacity: enabled ? 1 : 0.75
    delegate: MenuItem {
        width: ListView.view.width
        // textAt entiende cualquier tipo de modelo (listas de texto, de objetos o de la aplicación)
        text: { c.count; c.textRole; return c.textAt(index) }
        checkable: true
        checked: c.currentIndex === index
        highlighted: c.highlightedIndex === index
        hoverEnabled: c.hoverEnabled
    }
    indicator: Text {
        x: c.width - width - 12; y: (c.height - height) / 2
        text: "⌄"; color: c.palette.buttonText; font.pixelSize: 15
    }
    contentItem: T.TextField {
        text: c.editable ? c.editText : c.displayText
        enabled: c.editable; autoScroll: c.editable; readOnly: c.down
        inputMethodHints: c.inputMethodHints; validator: c.validator
        selectByMouse: c.selectTextByMouse
        font: c.font
        color: c.palette.buttonText
        selectionColor: c.palette.highlight
        verticalAlignment: Text.AlignVCenter
        clip: true
    }
    background: Glass {
        implicitWidth: 140; implicitHeight: 32
        level: c.down ? 2 : c.hovered ? 1 : 0
        focusRing: c.visualFocus ? c.palette.highlight : "transparent"
    }
    popup: T.Popup {
        y: c.height + 4
        width: Math.max(c.width, 180)
        height: Math.min(contentItem.implicitHeight + 12, c.Window.height - topMargin - bottomMargin)
        topMargin: 6; bottomMargin: 6; padding: 6
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: c.delegateModel
            currentIndex: c.highlightedIndex
            highlightMoveDuration: 0
        }
        background: Sheet {}
        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 120 } }
    }
}
