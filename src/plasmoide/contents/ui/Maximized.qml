// ¿Hay alguna ventana maximizada, a pantalla completa o encima de la zona del dock (dodgeRect),
// en este escritorio y esta pantalla?  Se mete en un Loader por si este módulo falta.
import QtQuick
import org.kde.taskmanager as TaskManager

Item {
    id: m
    property rect screenRect: Qt.rect(0, 0, 0, 0)
    property rect dodgeRect: Qt.rect(0, 0, 0, 0)
    // La zona se aplica un momento después, nunca en el acto: el ancho del dock cambia mientras
    // Plasma todavía está agregando la ventana, y cambiar el filtro justo ahí tumba plasmashell.
    property rect zona: Qt.rect(0, 0, 0, 0)
    readonly property bool hasDodge: zona.width > 0 && zona.height > 0
    property bool any: false
    onDodgeRectChanged: aplicarZona.restart()
    Timer { id: aplicarZona; interval: 120; onTriggered: m.zona = m.dodgeRect }

    TaskManager.VirtualDesktopInfo { id: desks }
    TaskManager.ActivityInfo { id: acts }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: true
        virtualDesktop: desks.currentDesktop
        filterByActivity: true
        activity: acts.currentActivity
        filterByScreen: m.screenRect.width > 0
        screenGeometry: m.screenRect
    }
    // las ventanas que tocan la franja del dock
    Loader {
        id: dodge
        active: m.hasDodge
        onLoaded: Qt.callLater(m.refresh)
        sourceComponent: Component {
            Item {
                readonly property int count: franja.count
                onCountChanged: Qt.callLater(m.refresh)
                TaskManager.TasksModel {
                    id: franjaModelo
                    groupMode: TaskManager.TasksModel.GroupDisabled
                    filterByVirtualDesktop: true
                    virtualDesktop: desks.currentDesktop
                    filterByActivity: true
                    activity: acts.currentActivity
                    filterByScreen: m.screenRect.width > 0
                    screenGeometry: m.screenRect
                    filterByRegion: TaskManager.RegionFilterMode.Intersect
                    filterHidden: true
                    filterMinimized: true
                    regionGeometry: m.zona
                }
                Repeater { id: franja; model: franjaModelo; delegate: Item {} }
            }
        }
    }
    // Se revisa cada ventana cada vez que alguna entra, sale o cambia de estado
    function refresh() {
        var found = dodge.item !== null && dodge.item.count > 0
        for (var i = 0; !found && i < rep.count; i++) {
            var it = rep.itemAt(i)
            if (it && it.hit) found = true
        }
        any = found
    }
    Repeater {
        id: rep
        model: tasks
        delegate: Item {
            required property var model
            readonly property bool hit: model.IsWindow === true
                && model.IsMinimized !== true
                && model.IsSkipTaskbar !== true
                && (model.IsMaximized === true || model.IsFullScreen === true)
            onHitChanged: Qt.callLater(m.refresh)
            Component.onCompleted: Qt.callLater(m.refresh)
            Component.onDestruction: Qt.callLater(m.refresh)
        }
        onCountChanged: Qt.callLater(m.refresh)
    }
    onHasDodgeChanged: Qt.callLater(refresh)
}
