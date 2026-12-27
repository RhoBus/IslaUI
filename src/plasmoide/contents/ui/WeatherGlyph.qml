// Icono del clima dibujado según el código del tiempo y si es de día.
import QtQuick

Canvas {
    id: g
    property int code: 0
    property bool day: true
    readonly property string kind: code === 0 ? "clear" : (code <= 2 ? "partly" : (code === 3 ? "cloud" : (code === 45 || code === 48 ? "fog"
                                   : (code >= 95 ? "storm" : ((code >= 71 && code <= 77) || code === 85 || code === 86 ? "snow" : "rain")))))
    onKindChanged: requestPaint()
    onDayChanged: requestPaint()
    onWidthChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onPaint: {
        var c = getContext("2d"), s = width / 100
        c.reset(); c.scale(s, s); c.lineCap = "round"; c.lineJoin = "round"
        function circle(x, y, r, col) { c.fillStyle = col; c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI); c.fill() }
        function sun(x, y, r) {
            c.strokeStyle = "#ffd60a"; c.lineWidth = r * 0.24
            for (var i = 0; i < 8; i++) {
                var a = i * Math.PI / 4
                c.beginPath(); c.moveTo(x + Math.cos(a) * r * 1.45, y + Math.sin(a) * r * 1.45)
                c.lineTo(x + Math.cos(a) * r * 1.9, y + Math.sin(a) * r * 1.9); c.stroke()
            }
            circle(x, y, r, "#ffd60a")
        }
        function moon(x, y, r) {                    // luna creciente
            c.fillStyle = "#f4f1d0"; c.beginPath()
            c.arc(x, y, r, 0.30 * Math.PI, 1.70 * Math.PI, false)
            c.bezierCurveTo(x - r * 0.05, y - r * 0.55, x - r * 0.05, y + r * 0.55, x + r * 0.59, y + r * 0.81)
            c.fill()
        }
        function star(x, y, r) {
            c.fillStyle = "#ffffff"; c.beginPath(); c.moveTo(x, y - r)
            c.quadraticCurveTo(x, y, x + r, y); c.quadraticCurveTo(x, y, x, y + r)
            c.quadraticCurveTo(x, y, x - r, y); c.quadraticCurveTo(x, y, x, y - r); c.fill()
        }
        function cloud(x, y, k, col) {
            c.fillStyle = col; c.beginPath()
            c.arc(x - 20 * k, y + 6 * k, 15 * k, 0.5 * Math.PI, 1.5 * Math.PI)
            c.arc(x - 2 * k, y - 8 * k, 22 * k, Math.PI, 1.85 * Math.PI)
            c.arc(x + 22 * k, y + 4 * k, 17 * k, 1.35 * Math.PI, 0.5 * Math.PI)
            c.closePath(); c.fill()
        }
        if (kind === "clear") {
            if (day) sun(50, 50, 24)
            else { moon(48, 52, 34); star(80, 24, 9); star(68, 8, 5); star(88, 50, 5) }
        } else if (kind === "partly") {
            if (day) sun(62, 34, 18); else { moon(64, 34, 24); star(90, 16, 7) }
            cloud(46, 60, 1.05, "#f4f6fa")
        } else if (kind === "cloud") {
            cloud(62, 38, 0.8, "#c3cbd6"); cloud(45, 58, 1.1, "#f4f6fa")
        } else if (kind === "fog") {
            cloud(50, 36, 1.0, "#e6eaf0")
            c.strokeStyle = "#dfe4ec"; c.lineWidth = 6
            for (var f = 0; f < 3; f++) { c.beginPath(); c.moveTo(18 + f * 6, 64 + f * 12); c.lineTo(76 + (f % 2) * 8, 64 + f * 12); c.stroke() }
        } else {
            cloud(50, 36, 1.1, kind === "storm" ? "#b6bfcc" : "#f4f6fa")
            if (kind === "rain") {
                c.strokeStyle = "#64d2ff"; c.lineWidth = 6
                for (var i = 0; i < 3; i++) { c.beginPath(); c.moveTo(34 + i * 18, 68); c.lineTo(28 + i * 18, 86); c.stroke() }
            } else if (kind === "snow") {
                for (var n = 0; n < 5; n++) circle(24 + n * 13, 70 + (n % 2) * 16, 4.5, "#ffffff")
            } else {
                c.fillStyle = "#ffd60a"; c.beginPath()
                c.moveTo(52, 52); c.lineTo(36, 76); c.lineTo(48, 76); c.lineTo(42, 98); c.lineTo(66, 68); c.lineTo(53, 68); c.lineTo(60, 52)
                c.closePath(); c.fill()
            }
        }
    }
}
