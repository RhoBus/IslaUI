// El estante: los estuches de todos tus álbumes flotando. El del centro se abre al tocarlo.
import QtQuick

Item {
    id: vista
    property var albumes: []            // [{ nombre, sub, c, k }]
    property var canciones: []          // toda la biblioteca
    property var claveDe
    property string sonandoRuta: ""
    property string claveSonando: ""
    property bool mover: false
    property bool abierto: false
    property int sel: 0
    signal tocar(var lista, int i)
    property bool quieto: false         // equipos modestos: los estuches no flotan ni giran
    signal lento()                      // el 3D va a tirones
    property int tropiezos: 0
    // mientras algo se desliza o se abre se mide cuánto tarda cada fotograma
    FrameAnimation {
        property int cuenta: 0
        property real suma: 0
        running: vista.en3d && vista.visible && (Math.abs(vista.pos - vista.sel) > 0.002 || Math.abs(vista.apertura - (vista.abierto ? 1 : 0)) > 0.002)
        onTriggered: if (++cuenta > 1) suma += Math.min(0.5, frameTime)      // los primeros cargan texturas
        onRunningChanged: {
            if (running) { cuenta = 0; suma = 0; return }
            if (cuenta < 3 || suma < 0.25) return       // movimiento cortado a medias: no dice nada
            // menos de 25 por segundo en varios movimientos: este equipo no puede con el 3D
            vista.tropiezos = suma / (cuenta - 1) > 0.04 ? vista.tropiezos + 1 : Math.max(0, vista.tropiezos - 1)
            if (vista.tropiezos >= 3) { vista.tropiezos = 0; vista.lento() }
        }
    }
    property bool tres: false           // 3D de verdad (fuera de modo Ligero); si no carga, el estuche plano
    readonly property bool en3d: escena.status === Loader.Ready

    readonly property var elegido: albumes[Math.max(0, Math.min(sel, albumes.length - 1))] || null
    function cancionesDe(k) { return canciones.filter(c => claveDe(c) === k).sort((a, b) => a.n - b.n || a.t.localeCompare(b.t)) }
    function irASonando() {
        for (var i = 0; i < albumes.length; i++) if (albumes[i].k === claveSonando) { sel = i; return }
    }
    function pasar(n) {
        var i = Math.max(0, Math.min(albumes.length - 1, sel + n))
        if (i !== sel) { abierto = false; sel = i }
    }
    onVisibleChanged: if (visible) { abierto = false; llegando = true; irASonando(); llegando = false }
    onClaveSonandoChanged: if (!abierto) irASonando()

    property bool llegando: false
    property real pos: sel
    Behavior on pos { enabled: !vista.llegando; NumberAnimation { duration: 620; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.32, 0.72, 0, 1, 1, 1] } }
    property real apertura: abierto ? 1 : 0
    Behavior on apertura { NumberAnimation { duration: 680; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.32, 0.72, 0, 1, 1, 1] } }
    property real fase: 0
    NumberAnimation on fase {
        from: 0; to: 1; duration: 13000; loops: Animation.Infinite
        running: vista.visible && !vista.quieto; paused: running && !vista.mover
    }

    readonly property real cerrado: Math.max(150, Math.min(height * 0.78, width * 0.4))
    readonly property real abiertoLado: Math.max(150, Math.min(height * 0.9, (width - 56) / 2.1))
    readonly property real lado: cerrado + (abiertoLado - cerrado) * apertura

    // arrastrar o girar la rueda pasa de álbum
    MouseArea {
        anchors.fill: parent
        property real desde: 0
        property real rueda: 0
        // en 3D la lista de la tapa también se maneja desde aquí
        function sobreLista(e) { return vista.en3d && vista.abierto && escena.item.enTapa(e.x - escena.x, e.y - escena.y) }
        // sobre la lista solo vale dónde se apretó: al soltar, Qt entrega unas coordenadas que no son
        property var enLista: null
        onPressed: (e) => { desde = e.x; enLista = sobreLista(e) ? Qt.point(e.x, e.y) : null }
        onCanceled: enLista = null
        onReleased: (e) => {
            if (enLista) { escena.item.tocarEn(enLista.x - escena.x, enLista.y - escena.y); return }
            if (Math.abs(e.x - desde) > 50) { vista.pasar(e.x < desde ? 1 : -1); return }
            if (!vista.en3d) return
            var i = escena.item.cual(e.x - escena.x, e.y - escena.y)
            if (i === vista.sel) vista.abierto = !vista.abierto; else if (i >= 0) vista.pasar(i - vista.sel)
        }
        onWheel: (w) => {
            if (sobreLista(w)) { escena.item.rodar(w.angleDelta.y); return }
            rueda += w.angleDelta.x || w.angleDelta.y
            if (Math.abs(rueda) >= 120) { vista.pasar(rueda > 0 ? -1 : 1); rueda = 0 }
        }
    }

    Loader {
        id: escena
        // más alto que la zona: al abrirse, la tapa sobresale por la perspectiva
        anchors.fill: parent; anchors.topMargin: -56; anchors.bottomMargin: -56
        source: vista.tres ? "Estante3D.qml" : ""
        onLoaded: item.vista = vista
    }

    Repeater {
        model: vista.en3d ? 0 : vista.albumes.length
        delegate: Loader {
            id: hueco
            required property int index
            readonly property real d: index - vista.pos          // distancia al centro
            readonly property real cerca: Math.min(1, Math.abs(d))
            readonly property var dato: vista.albumes[index]
            active: vista.visible && Math.abs(d) < (vista.quieto ? 1.6 : 2.4)
            z: 10 - Math.abs(d)
            // sin ancho ni alto propios: el Loader toma los del estuche
            readonly property real abre: vista.apertura * (1 - cerca)
            x: vista.width / 2 - width / 2 + d * vista.lado * (1.34 + 0.55 * vista.apertura)
            y: (vista.height - vista.lado) / 2 - d * vista.lado * 0.09 * (1 - vista.apertura)
            scale: 1 - 0.14 * cerca
            opacity: 1 - 0.18 * cerca
            // flota: cada uno a su ritmo; abierto se pone casi de frente para leer
            readonly property real a: vista.fase * 2 * Math.PI + index * 1.7
            readonly property real suelto: 1 - abre
            rotation: suelto * (-7 + 2.5 * Math.sin(a))
            // se inclina lo bastante para que se le vean los cantos
            readonly property real giroY: suelto * (19 + 12 * Math.sin(a) + d * 8) + abre * 5
            readonly property real giroX: suelto * (5 + 8 * Math.sin(2 * a)) + abre * 2
            transform: [
                Rotation { origin.x: hueco.width / 2; origin.y: hueco.height / 2; axis { x: 0; y: 1; z: 0 } angle: hueco.giroY },
                Rotation { origin.x: hueco.width / 2; origin.y: hueco.height / 2; axis { x: 1; y: 0; z: 0 } angle: hueco.giroX }
            ]
            layer.enabled: active
            layer.smooth: true
            layer.sourceRect: Qt.rect(-vista.lado * 0.26, -vista.lado * 0.16, width + vista.lado * 0.4, height + vista.lado * 0.32)   // margen para los cantos y la tapa al girar
            sourceComponent: Estuche {
                portada: hueco.dato.c
                tinte: typeof Puente !== "undefined" ? Puente.tinte(hueco.dato.c) : "#e8f4ff"
                album: hueco.dato.nombre
                artista: hueco.dato.sub
                lado: vista.lado
                giroX: hueco.giroX
                giroY: hueco.giroY
                apertura: hueco.abre
                canciones: hueco.abre > 0 ? vista.cancionesDe(hueco.dato.k) : []
                sonandoRuta: vista.sonandoRuta
                girar: vista.mover && !vista.quieto && hueco.dato.k === vista.claveSonando
                onTocar: (i) => vista.tocar(canciones, i)
                onPulsado: if (hueco.index === vista.sel) vista.abierto = !vista.abierto; else vista.pasar(hueco.index - vista.sel)
            }
        }
    }
}
