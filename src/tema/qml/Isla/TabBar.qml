import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl

T.TabBar {
    id: c
    implicitWidth: Math.max(implicitBackgroundWidth, contentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight, contentHeight + topPadding + bottomPadding)
    padding: 3; spacing: 2
    // todas del ancho de la más larga, para que ningún título se corte
    contentWidth: {
        var w = 0
        for (var i = 0; i < count; ++i) w = Math.max(w, itemAt(i).implicitWidth)
        return count * w + Math.max(0, count - 1) * spacing
    }
    contentItem: ListView {
        model: c.contentModel; currentIndex: c.currentIndex
        spacing: c.spacing; orientation: ListView.Horizontal
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.AutoFlickIfNeeded
        snapMode: ListView.SnapToItem
        highlightMoveDuration: 0
    }
    background: Glass { radius: 14 }
}
