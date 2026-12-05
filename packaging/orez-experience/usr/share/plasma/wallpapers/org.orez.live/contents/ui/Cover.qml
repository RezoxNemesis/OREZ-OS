import QtQuick
import QtQuick.Window
import org.kde.taskmanager as TaskManager

// Is this screen covered by a maximised or full-screen window? Then the wallpaper rests (the film pauses, the drawing stops).
Item {
    id: c
    property bool covered: false
    function look() {
        var R = TaskManager.AbstractTasksModel, on = false;
        for (var k = 0; k < tasks.count && k < 80; k++) {
            var ix = tasks.index(k, 0);
            if (tasks.data(ix, R.IsWindow) === true && tasks.data(ix, R.IsMinimized) !== true
                && (tasks.data(ix, R.IsFullScreen) === true || tasks.data(ix, R.IsMaximized) === true)) { on = true; break; }
        }
        c.covered = on;
    }
    Timer { id: soon; interval: 400; onTriggered: c.look() }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: true
        filterByActivity: true
        filterByScreen: true
        screenGeometry: Qt.rect(Screen.virtualX, Screen.virtualY, Screen.width, Screen.height)
        onDataChanged: soon.restart()
        onCountChanged: soon.restart()
        onActiveTaskChanged: soon.restart()
        Component.onCompleted: c.look()
    }
}
