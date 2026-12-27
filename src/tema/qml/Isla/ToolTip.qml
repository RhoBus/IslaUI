import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.ToolTip {
    id: c
    x: parent ? (parent.width - implicitWidth) / 2 : 0
    y: -implicitHeight - 6
    implicitWidth: Math.max(implicitBackgroundWidth, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: implicitContentHeight + topPadding + bottomPadding
    margins: 6; padding: 7; horizontalPadding: 11
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutsideParent | T.Popup.CloseOnReleaseOutsideParent
    contentItem: Text { text: c.text; font: c.font; color: c.palette.windowText; wrapMode: Text.Wrap }
    background: Sheet { implicitWidth: 0; radius: 11 }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 120 } }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 100 } }
}
