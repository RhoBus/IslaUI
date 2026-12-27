import QtQuick
import Cristal

Card {
    id: c
    property var rows: []
    Repeater {
        model: c.rows
        delegate: RowDelegate { r: modelData; first: index === 0; width: c.width }
    }
}
