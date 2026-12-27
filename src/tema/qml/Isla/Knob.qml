// Pulgar de Tahoe: cápsula blanca que, al presionarla, crece y se vuelve una lente de vidrio
import QtQuick

Rectangle {
    id: k
    property bool held: false
    property real baseWidth: 30
    property real baseHeight: 20
    width: held ? baseWidth * 1.3 : baseWidth
    height: held ? baseHeight * 1.45 : baseHeight
    radius: height / 2
    color: held ? Qt.rgba(1, 1, 1, 0.12) : "white"
    border.width: held ? 1.5 : 0
    border.color: Qt.rgba(1, 1, 1, 0.75)
    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
    Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
    Behavior on color { ColorAnimation { duration: 140 } }
    Rectangle {   // reflejo de la lente
        visible: k.held
        x: k.radius * 0.6; y: 3
        width: k.width - x * 2; height: k.height * 0.28
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.28)
    }
}
