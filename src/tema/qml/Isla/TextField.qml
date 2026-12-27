import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.TextField {
    id: c
    implicitWidth: implicitBackgroundWidth + leftInset + rightInset || Math.max(contentWidth, placeholder.implicitWidth) + leftPadding + rightPadding
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset, contentHeight + topPadding + bottomPadding, placeholder.implicitHeight + topPadding + bottomPadding)
    padding: 7; leftPadding: 12; rightPadding: 12
    color: palette.text
    selectionColor: palette.highlight
    selectedTextColor: palette.highlightedText
    placeholderTextColor: Qt.rgba(palette.text.r, palette.text.g, palette.text.b, 0.5)
    verticalAlignment: TextInput.AlignVCenter
    selectByMouse: true
    PlaceholderText {
        id: placeholder
        x: c.leftPadding; y: c.topPadding
        width: c.width - (c.leftPadding + c.rightPadding)
        height: c.height - (c.topPadding + c.bottomPadding)
        text: c.placeholderText; font: c.font; color: c.placeholderTextColor
        verticalAlignment: c.verticalAlignment; elide: Text.ElideRight
        visible: !c.length && !c.preeditText && (!c.activeFocus || c.horizontalAlignment !== Qt.AlignHCenter)
    }
    background: Glass {
        implicitWidth: 200; implicitHeight: 34
        focusRing: c.activeFocus ? c.palette.highlight : "transparent"
    }
}
