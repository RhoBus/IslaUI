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
    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] } }
    Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.04, 0, 0.08, 0.137, 0.12, 0.274, 0.173, 0.456, 0.227, 0.639, 0.28, 0.759, 0.347, 0.909, 0.413, 0.974, 0.48, 1.002, 0.56, 1.037, 0.64, 1.026, 0.72, 1.019, 0.813, 1.012, 0.907, 1, 1, 1] } }
    Behavior on color { ColorAnimation { duration: 140 } }
    Rectangle {   // reflejo de la lente
        visible: k.held
        x: k.radius * 0.6; y: 3
        width: k.width - x * 2; height: k.height * 0.28
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.28)
    }
}
