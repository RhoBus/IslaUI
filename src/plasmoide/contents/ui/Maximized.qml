// Dice si en el escritorio virtual actual hay alguna ventana maximizada (o a pantalla completa) a la vista
import QtQuick
import QtQml.Models
import org.kde.taskmanager as TaskManager

Item {
    id: m
    property bool any: false

    TaskManager.VirtualDesktopInfo { id: vd }
    TaskManager.ActivityInfo { id: ai }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        virtualDesktop: vd.currentDesktop
        activity: ai.currentActivity
        filterByVirtualDesktop: true
        filterByActivity: true
    }
    function recount() {
        for (var i = 0; i < inst.count; i++) {
            var o = inst.objectAt(i)
            if (o && o.full) { any = true; return }
        }
        any = false
    }
    Instantiator {
        id: inst
        model: tasks
        delegate: QtObject {
            required property var model
            readonly property bool full: (model.IsMaximized === true || model.IsFullScreen === true) && model.IsMinimized !== true
            onFullChanged: Qt.callLater(m.recount)
        }
        onObjectAdded: Qt.callLater(m.recount)
        onObjectRemoved: Qt.callLater(m.recount)
    }
}
