// Keep y OneNote se abren en el navegador, donde no se pueden poner botones. Mientras una de esas
// ventanas está activa, este botón se sienta sobre su barra de título y deja cambiar de app de notas.
import QtQml.Models
import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.layershell as LayerShell
import org.kde.taskmanager as TaskManager
import org.kde.plasma.plasma5support as P5Support

Item {
    id: raiz
    property string scriptDir: ""
    property var pinFn: null
    property var ventana: null          // la ventana de Keep u OneNote que está activa
    property bool quieta: false         // el botón solo se ve cuando la ventana se ha asentado
    property int margen: 10             // sitio que ocupan los botones de la ventana, si están a la izquierda

    // Mover la superficie del botón a cada paso hacía que parpadeara: mientras la ventana se mueve
    // o se anima, se esconde, y aparece en su sitio cuando para.
    function esperar() { quieta = false; reposo.restart() }
    Timer { id: reposo; interval: 280; onTriggered: { boton.colocar(); raiz.quieta = raiz.ventana !== null } }

    TaskManager.TasksModel {
        id: tareas
        groupMode: TaskManager.TasksModel.GroupDisabled
    }
    Instantiator {
        model: tareas
        delegate: QtObject {
            id: t
            // Notas de Isla comparte identidad con ellas: se distinguen por el título
            readonly property bool es: model.IsActive === true && model.IsMinimized !== true && model.IsFullScreen !== true
                && /org\.islaui\.notas|keep\.google\.com|onenote\.com/i.test(String(model.AppId))
                && /Keep|OneNote/i.test(String(model.display))
            readonly property rect caja: model.Geometry
            onEsChanged: { if (es) { if (raiz.ventana !== t) { raiz.ventana = t; raiz.esperar() } else reposo.stop() } else if (raiz.ventana === t) perder.restart() }
            // un parpadeo de «activa» no debe quitar el botón
            property Timer perder: Timer { interval: 150; onTriggered: if (!t.es && raiz.ventana === t) raiz.ventana = null }
            onCajaChanged: if (raiz.ventana === t) raiz.esperar()
            Component.onCompleted: if (es) { raiz.ventana = t; raiz.esperar() }
        }
        onObjectRemoved: (i, o) => { if (raiz.ventana === o) raiz.ventana = null }
    }
    onVentanaChanged: if (!ventana) { quieta = false; reposo.stop(); boton.visible = false }
    P5Support.DataSource {
        engine: "executable"
        connectedSources: ["kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft"]
        onNewData: (source, data) => { raiz.margen = String(data["stdout"] || "").indexOf("X") >= 0 ? 92 : 10; disconnectSource(source) }
    }

    P5Support.DataSource { id: exec; engine: "executable"; onNewData: (source, data) => disconnectSource(source) }

    Window {
        id: boton
        property real izq: 0
        property real arriba: 0
        transientParent: null
        visible: false
        color: "transparent"
        flags: Qt.FramelessWindowHint
        width: 140; height: 28
        LayerShell.Window.scope: "notas-boton"
        LayerShell.Window.layer: LayerShell.Window.LayerOverlay
        LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorLeft
        LayerShell.Window.exclusionZone: -1
        LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
        LayerShell.Window.margins.left: Math.round(izq)
        LayerShell.Window.margins.top: Math.round(arriba)

        function colocar() {
            var v = raiz.ventana
            if (!v) { visible = false; return }
            var g = v.caja, cx = g.x + g.width / 2, cy = g.y + 10, lista = Qt.application.screens, s = lista[0]
            for (var i = 0; i < lista.length; i++) {
                var p = lista[i]
                if (cx >= p.virtualX && cx < p.virtualX + p.width && cy >= p.virtualY && cy < p.virtualY + p.height) s = p
            }
            if (!s) return
            if (screen !== s) {                 // para cambiar de monitor hay que volver a crearla
                visible = false
                screen = s
                if (raiz.pinFn) raiz.pinFn(boton, s)
            }
            izq = Math.max(0, Math.min(s.width - width, g.x - s.virtualX + raiz.margen))
            arriba = Math.max(0, g.y - s.virtualY + 4)
            visible = true
        }
        Component.onCompleted: if (raiz.pinFn && screen) raiz.pinFn(boton, screen)

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: zona.containsMouse ? "#0a84ff" : Qt.alpha(Kirigami.Theme.backgroundColor, 0.94)
            border.width: 1
            opacity: raiz.quieta ? 1 : 0
            Behavior on opacity { enabled: raiz.quieta; NumberAnimation { duration: 180 } }
            border.color: Qt.alpha(Kirigami.Theme.textColor, 0.18)
            scale: zona.pressed ? 0.93 : 1
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
            Behavior on color { ColorAnimation { duration: 150 } }
            Text {
                anchors.centerIn: parent
                text: "⇄  Cambiar de app"
                color: zona.containsMouse ? "white" : Kirigami.Theme.textColor
                font.pixelSize: 12; font.weight: Font.DemiBold
            }
            MouseArea {
                id: zona
                anchors.fill: parent
                hoverEnabled: true
                enabled: raiz.quieta
                onClicked: exec.connectSource("setsid -f sh '" + raiz.scriptDir.replace(/'/g, "'\\''") + "/notas.sh' abrir elegir >/dev/null 2>&1")
            }
        }
    }
}
