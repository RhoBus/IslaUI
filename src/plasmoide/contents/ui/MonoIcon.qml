// Icono de aplicación convertido a un solo color (como los de una barra de menús): todos del mismo tamaño.
// Si el icono es una insignia rellena, el dibujo interior queda recortado.
import QtQuick

Item {
    id: mi
    property string file: ""
    property color tint: "white"
    property int size: 19
    width: size; height: size
    readonly property string url: file === "" ? "" : "file://" + file.split("/").map(encodeURIComponent).join("/")

    property var shot: null        // captura a 96x96 exactos (no depende de la escala de la pantalla)
    onUrlChanged: shot = null
    onTintChanged: cv.requestPaint()

    Item {
        opacity: 0
        Image {
            id: img
            width: 96; height: 96
            source: mi.url
            sourceSize: Qt.size(96, 96)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            onStatusChanged: if (status === Image.Ready) grabT.restart()
        }
    }
    Timer {
        id: grabT
        interval: 60
        onTriggered: {
            var ok = img.grabToImage(function (res) { mi.shot = res; cv.loadImage(res.url); cv.requestPaint() }, Qt.size(96, 96))
            if (!ok) restart()      // la ventana aún no está a la vista
        }
    }
    // si no hay imagen: un punto discreto en su lugar
    Rectangle {
        visible: mi.url === "" || img.status === Image.Error
        anchors.centerIn: parent
        width: 8; height: 8; radius: 4; color: mi.tint
    }
    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.mipmap: true
        layer.textureSize: Qt.size(96, 96)
        visible: mi.shot !== null
        Canvas {
            id: cv
            width: 96; height: 96
            scale: mi.size / 96
            transformOrigin: Item.TopLeft
            smooth: true
            onImageLoaded: requestPaint()
            onPaint: {
                var c = getContext("2d")
                c.reset()
                if (mi.shot === null || !isImageLoaded(mi.shot.url)) return
                c.drawImage(mi.shot.url, 0, 0, 96, 96)
                var d = c.getImageData(0, 0, 96, 96), p = d.data
                var x0 = 96, y0 = 96, x1 = -1, y1 = -1, n = 0, i, x, y
                var bins = {}, top = null
                for (y = 0; y < 96; y++) for (x = 0; x < 96; x++) {
                    i = (y * 96 + x) * 4
                    if (p[i + 3] > 40) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y }
                    if (p[i + 3] > 200) {
                        n++
                        var key = (p[i] >> 5) + "," + (p[i + 1] >> 5) + "," + (p[i + 2] >> 5)
                        var b = bins[key] || (bins[key] = [0, 0, 0, 0])
                        b[0]++; b[1] += p[i]; b[2] += p[i + 1]; b[3] += p[i + 2]
                        if (!top || b[0] > top[0]) top = b
                    }
                }
                if (x1 < 0) return
                var bw = x1 - x0 + 1, bh = y1 - y0 + 1
                var badge = top !== null && n / (bw * bh) > 0.62
                var r = 0, g = 0, bl = 0, cut = null
                if (badge) {
                    r = top[1] / top[0]; g = top[2] / top[0]; bl = top[3] / top[0]
                    var far = 0
                    cut = []
                    for (i = 0; i < p.length; i += 4) {
                        var dist = Math.abs(p[i] - r) + Math.abs(p[i + 1] - g) + Math.abs(p[i + 2] - bl)
                        var t = Math.max(0, Math.min(1, (dist - 70) / 110))
                        cut.push(t)
                        if (t > 0.5 && p[i + 3] > 200) far++
                    }
                    if (far / n < 0.03) cut = null      // liso: no se recorta
                    else if (far / n > 0.55) {          // multicolor (p. ej. navegadores): se marcan las fronteras entre colores
                        for (i = 0; i < cut.length; i++) {
                            var e = 0, steps = [8, -8, 768, -768]     // 2 puntos a cada lado
                            for (var s2 = 0; s2 < 4; s2++) {
                                var j = i * 4 + steps[s2]
                                if (j >= 0 && j < p.length && p[j + 3] > 200 && Math.abs(p[j] - p[i * 4]) + Math.abs(p[j + 1] - p[i * 4 + 1]) + Math.abs(p[j + 2] - p[i * 4 + 2]) > 90) e = 1
                            }
                            cut[i] = e
                        }
                    }
                }
                // opacidad final de cada punto
                var al = new Array(96 * 96)
                for (i = 0; i < al.length; i++) al[i] = p[i * 4 + 3] / 255 * (cut ? 1 - cut[i] : 1)
                // se pinta recortando el margen vacío, para que todos midan lo mismo
                var k = 90 / Math.max(bw, bh)
                var dw = Math.round(bw * k), dh = Math.round(bh * k), ox = Math.round((96 - dw) / 2), oy = Math.round((96 - dh) / 2)
                c.clearRect(0, 0, 96, 96)
                c.fillStyle = mi.tint
                for (y = 0; y < dh; y++) {
                    var ay = y0 + Math.min(bh - 1, Math.floor((y + 0.5) / k)), run = 0, prev = 0
                    for (x = 0; x <= dw; x++) {
                        var v = x < dw ? Math.round(al[ay * 96 + x0 + Math.min(bw - 1, Math.floor((x + 0.5) / k))] * 16) / 16 : -1
                        if (v !== prev) {
                            if (prev > 0) { c.globalAlpha = prev; c.fillRect(ox + run, oy + y, x - run, 1) }
                            run = x; prev = v
                        }
                    }
                }
                c.globalAlpha = 1
            }
        }
    }
}
