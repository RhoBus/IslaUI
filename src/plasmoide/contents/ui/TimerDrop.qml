// El temporizador cuando la píldora está ocupada: una gota que se desprende a su lado, como en iOS.
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: td
    property var host
    property var compact
    property var pill
    property bool leftSide: false        // si la derecha ya la ocupa la gota de una transferencia
    readonly property bool split: !!host && host.barMode && host.timerText !== "" && !!compact
                                  && (compact.mode === "media" || compact.mode === "job") && !host.islandCovering
    readonly property real d: pill ? pill.height : 32
    property real s: split ? 1 : 0
    Behavior on s { NumberAnimation { duration: 620; easing.type: Easing.InOutCubic } }
    onSChanged: if (s === 1 && host && host.kickPill) host.kickPill()
    readonly property real dir: leftSide ? -1 : 1
    readonly property real edge: !pill ? 0 : (leftSide ? pill.x : pill.x + pill.width)
    readonly property real cy: pill ? pill.y + pill.height / 2 : 0
    readonly property real cx: edge - dir * d / 2 + dir * s * (d + 9)
    visible: s > 0.01

    DropNeck {                           // solo por la derecha: nace junto a la orilla
        x: td.edge - 8
        width: Math.max(0, td.cx - x); height: td.height
        cx: td.cx - x; cy: td.cy
        r: td.d / 2
        n: td.leftSide ? 0 : 0.8 * (1 - Math.max(0, Math.min(1, (td.s - 0.55) / 0.4)))
        tint: bubble.color
        blurred: false
    }
    Rectangle {
        id: bubble
        property bool isGlass: true
        readonly property real stretch: Math.sin(Math.PI * td.s) * td.d * 0.22
        width: td.d + stretch; height: td.d - stretch * 0.4
        x: td.cx - width / 2; y: td.cy - height / 2
        radius: height / 2
        opacity: Math.min(1, td.s * 3)
        scale: ma.pressed ? 0.9 : (ma.containsMouse ? 1.1 : 1)
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
        color: Qt.alpha(Kirigami.Theme.textColor, 0.10)
        LiquidRimVivo { radius: parent.radius; k: 1.45 }
        Canvas {
            id: arc
            anchors.centerIn: parent
            width: td.d - 6; height: width
            readonly property real frac: td.host ? td.host.timerFrac : 0
            onFracChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"), m = width / 2, r = m - 1.5
                c.reset(); c.lineWidth = 2.5; c.lineCap = "round"
                c.strokeStyle = "rgba(255,159,10,0.25)"
                c.beginPath(); c.arc(m, m, r, 0, 2 * Math.PI); c.stroke()
                c.strokeStyle = "#ff9f0a"
                c.beginPath(); c.arc(m, m, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.max(0.01, frac)); c.stroke()
            }
        }
        Text {
            anchors.centerIn: parent
            text: !td.host ? "" : td.host.timerShort
            color: "#ff9f0a"; font.pixelSize: 9; font.weight: Font.Bold
        }
        MouseArea {
            id: ma
            anchors.fill: parent; anchors.margins: -4
            enabled: td.s > 0.9
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { var c = td.host.islandCard(); if (c) c.show_("timer") }
        }
    }
}
