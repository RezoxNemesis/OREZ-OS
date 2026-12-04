import QtQuick
import org.kde.taskmanager as TaskManager

// Tells the Island what the window in front is doing: full screen (a film, a game) or maximised.
Item {
    id: w
    property bool fullscreen: false
    property bool maximized: false
    function look() {
        var a = tasks.activeTask, ok = a !== undefined && a !== null && a.valid === true;
        w.fullscreen = ok && tasks.data(a, TaskManager.AbstractTasksModel.IsFullScreen) === true;
        w.maximized = ok && tasks.data(a, TaskManager.AbstractTasksModel.IsMaximized) === true;
    }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        onActiveTaskChanged: w.look()
        onDataChanged: w.look()
        onCountChanged: w.look()
        Component.onCompleted: w.look()
    }
}
