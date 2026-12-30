// El estante en 3D de verdad (Qt Quick 3D): cajas de cristal con grosor, disco dentro y tapa con bisagra.
// Solo dibuja; quién está en el centro y si está abierto lo decide VistaEstuche.
// Si falta Qt Quick 3D este archivo no carga y se usa el estuche plano.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Shapes
import QtQuick.Window
import QtQuick3D

Item {
    id: raiz
    property var vista                          // VistaEstuche

    readonly property real lado: vista ? vista.lado : 300
    readonly property real anchoCaja: 438       // medidas de la caja por dentro: 400 de disco + 38 de lomo
    readonly property real fondo: 46

    // la lista de la tapa abierta. Qt no le hace llegar bien los clics a algo pintado en 3D
    // (lo que hay debajo de la ventana se los queda a medias), así que aquí se calcula dónde caen
    property Node librito: null
    property ListView lista: null

    function enTapa(x, y) { return puntoEnLista(x, y) !== null }
    function puntoEnLista(x, y) {
        if (!vista || vista.apertura < 0.9 || !librito || !lista) return null
        // el rayo que sale de la cámara por ese punto, cortado con el plano del librito
        var a = librito.mapPositionFromScene(mundo.mapTo3DScene(Qt.vector3d(x * mundo.k, y * mundo.k, 0)))
        var b = librito.mapPositionFromScene(mundo.mapTo3DScene(Qt.vector3d(x * mundo.k, y * mundo.k, 1000)))
        if (Math.abs(a.z - b.z) < 0.001) return null
        var t = a.z / (a.z - b.z)
        var px = a.x + (b.x - a.x) * t, py = -(a.y + (b.y - a.y) * t)
        return Math.abs(px) <= 209 && Math.abs(py) <= 190 ? Qt.point(px + 209, py + 190) : null
    }
    function tocarEn(x, y) {
        var p = puntoEnLista(x, y)
        if (p === null || p.x < lista.x || p.x > lista.x + lista.width || p.y < lista.y || p.y > lista.y + lista.height) return
        var i = lista.indexAt(10, p.y - lista.y + lista.contentY)
        if (i >= 0) vista.tocar(lista.model, i)
    }
    function rodar(dy) {
        if (lista) lista.contentY = Math.max(lista.originY, Math.min(lista.originY + Math.max(0, lista.contentHeight - lista.height), lista.contentY - dy / 2))
    }

    // qué álbum hay en ese punto (-1: ninguno)
    function cual(x, y) {
        var r = mundo.pick(x * mundo.k, y * mundo.k)
        return r.objectHit && r.objectHit.album !== undefined ? r.objectHit.album : -1
    }

    // los dibujos que van pegados en las piezas: fuera de la vista, pero dibujándose
    Item {
        id: cajonera
        x: 100000
        Item {
            id: hojaAros
            width: 512; height: 512
            Repeater {
                model: 4
                delegate: Shape {
                    required property int index
                    width: 512; height: 512; rotation: index * 90
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: "#a0ffffff"; strokeWidth: 3; fillColor: "transparent"; PathAngleArc { centerX: 64; centerY: 64; radiusX: 46; radiusY: 46; startAngle: 100; sweepAngle: 250 } }
                    ShapePath { strokeColor: "#70ffffff"; strokeWidth: 2; fillColor: "transparent"; PathAngleArc { centerX: 64; centerY: 64; radiusX: 36; radiusY: 36; startAngle: 110; sweepAngle: 230 } }
                }
            }
        }
        Disco { id: hojaDestello; width: 512; height: 512; impreso: false }
    }
    Component { id: hojaDisco; Disco { width: 768; height: 768; luz: false; layer.enabled: true } }
    Component {
        id: hojaLomo
        Rectangle {
            property var dato
            property color tinte
            width: 76; height: 800; color: Qt.tint("#ee121013", Qt.alpha(tinte, 0.3))
            Row {
                anchors.centerIn: parent; anchors.verticalCenterOffset: -40; rotation: 90; spacing: 18
                Label { text: dato ? dato.sub.toUpperCase() : ""; color: "white"; font.pixelSize: 26; font.weight: Font.Bold; elide: Text.ElideRight; width: Math.min(implicitWidth, 310) }
                Label { text: dato ? dato.nombre : ""; color: "#c8ffffff"; font.pixelSize: 24; elide: Text.ElideRight; width: Math.min(implicitWidth, 310) }
            }
            Image { x: 6; width: 64; height: 64; y: parent.height - 74; source: dato ? dato.c : ""; sourceSize: Qt.size(96, 96); fillMode: Image.PreserveAspectCrop }
        }
    }

    View3D {
        id: mundo
        // Con la ventana maximizada serían más de 5 millones de puntos por fotograma: el 3D se dibuja
        // como mucho con «tope» y se estira; la biblioteca y los botones siguen a resolución completa
        readonly property real tope: 3600000
        readonly property real k: Math.min(1, Math.sqrt(tope / Math.max(1, raiz.width * raiz.height * Screen.devicePixelRatio * Screen.devicePixelRatio)))
        width: raiz.width * k; height: raiz.height * k
        transform: Scale { xScale: 1 / mundo.k; yScale: 1 / mundo.k }
        readonly property var vista: raiz.vista
        readonly property real lado: raiz.lado
        readonly property real anchoCaja: raiz.anchoCaja

        // una sola textura por dibujo compartido: si cada caja crea la suya, salen en blanco
        Texture { id: texAros; sourceItem: hojaAros }
        Texture { id: texDestello; sourceItem: hojaDestello }

        environment: SceneEnvironment {
            backgroundMode: SceneEnvironment.Transparent
            antialiasingMode: SceneEnvironment.MSAA; antialiasingQuality: SceneEnvironment.Medium
        }
        // a esta distancia, en el plano del centro una unidad es un punto de pantalla
        camera: camara
        PerspectiveCamera { id: camara; z: raiz.height / 2 / Math.tan(16 * Math.PI / 180); fieldOfView: 32 }
        DirectionalLight { eulerRotation: Qt.vector3d(-35, -30, 0); brightness: 1.1; ambientColor: "#707078" }
        DirectionalLight { eulerRotation: Qt.vector3d(20, 45, 0); brightness: 0.7 }

        component Vidrio: PrincipledMaterial { baseColor: "#e8f4ff"; opacity: 0.1; roughness: 0.08; specularAmount: 1; alphaMode: PrincipledMaterial.Blend; cullMode: Material.NoCulling }
        component Pintado: PrincipledMaterial { alphaMode: PrincipledMaterial.Blend; lighting: PrincipledMaterial.NoLighting }
        // las dos caras grandes: una sola hoja sin cálculo de luces (se ven igual y cuestan mucho menos)
        component Hoja: PrincipledMaterial { baseColor: "#e8f4ff"; alphaMode: PrincipledMaterial.Blend; lighting: PrincipledMaterial.NoLighting; cullMode: Material.NoCulling }
        component Canto: Model {
            id: canto
            property color tinta: "#e8f4ff"
            source: "#Cube"; materials: Vidrio { baseColor: canto.tinta; opacity: 0.34 }
        }
        component Hilo: Model {
            id: hilo
            property color tinta: "#e8f4ff"
            source: "#Cube"; materials: Pintado { baseColor: Qt.tint("#ffffff", Qt.alpha(hilo.tinta, 0.55)); opacity: 0.55 }
        }
        component Lamina: Model {
            id: lam
            property Item dibujo: null              // lo que se pinta solo para esta pieza
            property Texture mapa: null             // o una textura compartida
            property real alfa: 1
            property color tinta: "white"
            source: "#Rectangle"
            // un solo material: asignar «materials» otra vez lo añadiría detrás y se vería en blanco
            materials: Pintado {
                opacity: lam.alfa
                baseColor: lam.tinta
                baseColorMap: lam.mapa ? lam.mapa : propia
                Texture { id: propia; sourceItem: lam.dibujo; generateMipmaps: true; mipFilter: Texture.Linear }
            }
        }
        // las cuatro orillas y los hilos de luz de una caja de ancho × 400
        component Marco: Node {
            id: marco
            property real ancho: 438
            property real hondo: 46
            property color tinta: "#e8f4ff"
            Canto { tinta: marco.tinta; y: 200; scale: Qt.vector3d(marco.ancho / 100, 0.03, marco.hondo / 100) }
            Canto { tinta: marco.tinta; y: -200; scale: Qt.vector3d(marco.ancho / 100, 0.03, marco.hondo / 100) }
            Canto { tinta: marco.tinta; x: -marco.ancho / 2; scale: Qt.vector3d(0.03, 4, marco.hondo / 100) }
            Canto { tinta: marco.tinta; x: marco.ancho / 2; scale: Qt.vector3d(0.03, 4, marco.hondo / 100) }
            Repeater3D {
                model: [-1, 1]
                delegate: Node {
                    required property int modelData
                    z: modelData * marco.hondo / 2
                    Hilo { tinta: marco.tinta; y: 200; scale: Qt.vector3d(marco.ancho / 100, 0.014, 0.014) }
                    Hilo { tinta: marco.tinta; y: -200; scale: Qt.vector3d(marco.ancho / 100, 0.014, 0.014) }
                    Hilo { tinta: marco.tinta; x: -marco.ancho / 2; scale: Qt.vector3d(0.014, 4, 0.014) }
                    Hilo { tinta: marco.tinta; x: marco.ancho / 2; scale: Qt.vector3d(0.014, 4, 0.014) }
                }
            }
            Repeater3D {
                model: [Qt.point(-1, 1), Qt.point(1, 1), Qt.point(-1, -1), Qt.point(1, -1)]
                delegate: Hilo { required property point modelData; tinta: marco.tinta; x: modelData.x * marco.ancho / 2; y: modelData.y * 200; scale: Qt.vector3d(0.014, 0.014, marco.hondo / 100) }
            }
        }

        Repeater3D {
            model: mundo.vista ? mundo.vista.albumes.length : 0
            delegate: Loader3D {
                id: hueco
                required property int index
                readonly property real d: index - mundo.vista.pos
                readonly property real cerca: Math.min(1, Math.abs(d))
                readonly property var dato: mundo.vista.albumes[index]
                readonly property color tinte: typeof Puente !== "undefined" ? Puente.tinte(dato.c) : "#e8f4ff"
                readonly property real abre: mundo.vista.apertura * (1 - cerca)
                readonly property real suelto: 1 - abre
                readonly property real a: mundo.vista.fase * 2 * Math.PI + index * 1.7
                readonly property real giroY: suelto * (21 + 13 * Math.sin(a) + d * 7)
                readonly property real talla: mundo.lado / 400 * (1 - 0.14 * cerca) * (1 - 0.1 * abre - 0.1 * Math.sin(Math.PI * abre))

                active: mundo.visible && Math.abs(d) < 2.4
                x: d * mundo.lado * (1.34 + 0.75 * mundo.vista.apertura) + abre * mundo.lado * mundo.anchoCaja / 800 * 0.9
                y: d * mundo.lado * 0.09 * (1 - mundo.vista.apertura)
                z: -cerca * 80
                scale: Qt.vector3d(talla, talla, talla)
                opacity: 1 - 0.18 * cerca
                eulerRotation: Qt.vector3d(suelto * (5 + 8 * Math.sin(2 * a)), giroY, suelto * (7 - 2.5 * Math.sin(a)))

                sourceComponent: Node {
                    id: caja
                    property real vuelta: 0
                    property Item suDisco: null
                    property Item suLomo: null
                    Component.onCompleted: {
                        suDisco = hojaDisco.createObject(cajonera, { portada: hueco.dato.c })
                        suLomo = hojaLomo.createObject(cajonera, { dato: hueco.dato, tinte: hueco.tinte })
                    }
                    Component.onDestruction: { if (suDisco) suDisco.destroy(); if (suLomo) suLomo.destroy() }
                    NumberAnimation on vuelta {
                        from: 0; to: -360; duration: 9000; loops: Animation.Infinite
                        running: mundo.visible; paused: running && !(mundo.vista.mover && hueco.dato.k === mundo.vista.claveSonando)
                    }

                    // ---- bandeja: fondo de cristal, aros, disco y lomo ----
                    Model {
                        property int album: hueco.index
                        pickable: true
                        source: "#Rectangle"; z: -20; scale: Qt.vector3d(4.38, 4, 1); materials: Hoja { baseColor: hueco.tinte; opacity: 0.2 }
                    }
                    Lamina { x: 19; z: -18; scale: Qt.vector3d(4, 4, 1); mapa: texAros; alfa: 0.65; tinta: Qt.tint("#ffffff", Qt.alpha(hueco.tinte, 0.4)) }
                    Model {
                        source: "#Cylinder"; x: 19; z: -8; eulerRotation.x: 90; scale: Qt.vector3d(3.74, 0.06, 3.74)
                        materials: PrincipledMaterial { baseColor: "#c8ccd4"; metalness: 0.8; roughness: 0.25 }
                    }
                    Lamina { x: 19; z: -3; scale: Qt.vector3d(3.76, 3.76, 1); eulerRotation.z: caja.vuelta; dibujo: caja.suDisco }
                    Lamina { x: 19; z: -2; scale: Qt.vector3d(3.76, 3.76, 1); eulerRotation.z: hueco.giroY * 3; mapa: texDestello }
                    Lamina { x: -200; z: 0; scale: Qt.vector3d(0.38, 4, 1); dibujo: caja.suLomo }
                    Marco { tinta: hueco.tinte }

                    // ---- tapa: gira sobre la bisagra del lomo ----
                    Node {
                        x: -219; z: 25
                        eulerRotation.y: -167 * hueco.abre
                        Node {
                            x: 219
                            Model {
                                property bool tapa: true
                            property int album: hueco.index
                                pickable: true
                                source: "#Rectangle"; scale: Qt.vector3d(4.38, 4, 1); materials: Hoja { baseColor: hueco.tinte; opacity: 0.11 }
                            }
                            Lamina { x: 19; z: 2; scale: Qt.vector3d(4, 4, 1); mapa: texAros; tinta: Qt.tint("#ffffff", Qt.alpha(hueco.tinte, 0.4)) }
                            Marco { hondo: 6; tinta: hueco.tinte }
                            // por dentro, el librito con las canciones (se lee al abrir)
                            Node {
                                id: librito
                                z: -3; eulerRotation.y: 180
                                visible: hueco.abre > 0.3
                                opacity: Math.min(1, (hueco.abre - 0.3) * 2.5)
                                Rectangle {
                                    x: -209; y: -190; width: 418; height: 380
                                    color: Qt.tint("#f2141012", Qt.alpha(hueco.tinte, 0.14)); radius: 8; clip: true
                                    Label { id: titulo; x: 22; y: 20; width: parent.width - 44; text: hueco.dato.nombre; color: "white"; font.pixelSize: 21; font.weight: Font.Bold; elide: Text.ElideRight }
                                    Label { id: datos; x: 22; anchors.top: titulo.bottom; width: parent.width - 44; text: hueco.dato.sub + " · " + lista.count + (lista.count === 1 ? " canción" : " canciones"); color: "#8cffffff"; font.pixelSize: 14; elide: Text.ElideRight }
                                    Rectangle { id: raya; x: 22; anchors.top: datos.bottom; anchors.topMargin: 10; width: parent.width - 44; height: 1; color: "#22ffffff" }
                                    ListView {
                                        id: lista
                                        readonly property bool activa: hueco.abre > 0.5
                                        onActivaChanged: if (activa) { raiz.librito = librito; raiz.lista = lista }
                                        interactive: false
                                        layer.enabled: true; layer.smooth: true      // en 3D «clip» no recorta
                                        layer.textureSize: Qt.size(width * 3, height * 3); layer.mipmap: true
                                        x: 14; width: parent.width - 28; anchors.top: raya.bottom; anchors.topMargin: 8; anchors.bottom: parent.bottom; anchors.bottomMargin: 14
                                        clip: true; spacing: 2
                                        model: hueco.abre > 0 ? mundo.vista.cancionesDe(hueco.dato.k) : []
                                        boundsBehavior: Flickable.StopAtBounds
                                        ScrollBar.vertical: ScrollBar {}
                                        delegate: AbstractButton {
                                            id: fila
                                            required property var modelData
                                            required property int index
                                            readonly property bool esta: modelData.p === mundo.vista.sonandoRuta
                                            width: ListView.view.width; height: 36
                                            hoverEnabled: true; focusPolicy: Qt.NoFocus
                                            background: Rectangle {
                                                radius: 8; color: fila.esta ? "#26ffffff" : fila.hovered ? "#14ffffff" : "transparent"
                                                Rectangle { visible: fila.esta; width: 3; radius: 2; height: parent.height - 12; y: 6; color: "#0a84ff" }
                                            }
                                            contentItem: Item {
                                                Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: fila.esta ? "▶" : fila.modelData.n || fila.index + 1; color: "#80ffffff"; font.pixelSize: 12 }
                                                Label { x: 34; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 88; text: fila.modelData.t; color: "white"; font.pixelSize: 15; font.weight: fila.esta ? Font.DemiBold : Font.Normal; elide: Text.ElideRight }
                                                Label {
                                                    readonly property int s: Math.floor(fila.modelData.d / 1000)
                                                    anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                                                    text: Math.floor(s / 60) + ":" + (s % 60 < 10 ? "0" : "") + s % 60; color: "#66ffffff"; font.pixelSize: 12
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
