import QtQuick
import QtQuick.Window
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.Menu {
    id: c
    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset, implicitContentHeight + topPadding + bottomPadding)
    margins: 6; padding: 6; overlap: 4
    delegate: MenuItem {}
    contentItem: ListView {
        implicitHeight: contentHeight
        implicitWidth: {
            var w = 0
            for (var i = 0; i < c.count; ++i) w = Math.max(w, c.itemAt(i).implicitWidth)
            return w
        }
        model: c.contentModel
        interactive: c.Window.window ? contentHeight + c.topPadding + c.bottomPadding > c.Window.window.height : false
        clip: true
        currentIndex: c.currentIndex
    }
    background: Sheet {}
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 120 } }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 100 } }
}
