import QtQuick
import org.kde.taskmanager as TaskManager

// Tells the Island about the windows: is the one in front full screen or maximised, what is it, and which windows are open (not minimised).
Item {
    id: w
    property bool fullscreen: false
    property bool maximized: false
    property string frontTitle: ""
    property string frontApp: ""
    property var open: []                      // [{title, app}] of every window that is not minimised
    function txt(ix, role) { var v = tasks.data(ix, role); return v === undefined || v === null ? "" : String(v); }
    function look() {
        var R = TaskManager.AbstractTasksModel;
        var a = tasks.activeTask, ok = a !== undefined && a !== null && a.valid === true;
        w.fullscreen = ok && tasks.data(a, R.IsFullScreen) === true;
        w.maximized = ok && tasks.data(a, R.IsMaximized) === true;
        w.frontTitle = ok ? txt(a, Qt.DisplayRole) : "";
        w.frontApp = ok ? (txt(a, R.AppName) + " " + txt(a, R.AppId)) : "";
        var l = [];
        for (var k = 0; k < tasks.count && k < 60; k++) {
            var ix = tasks.index(k, 0);
            if (tasks.data(ix, R.IsWindow) === true && tasks.data(ix, R.IsMinimized) !== true) { l.push({ title: txt(ix, Qt.DisplayRole), app: txt(ix, R.AppName) + " " + txt(ix, R.AppId) }); }
        }
        w.open = l;
    }
    Timer { id: soon; interval: 120; onTriggered: w.look() }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        onActiveTaskChanged: soon.restart()
        onDataChanged: soon.restart()
        onCountChanged: soon.restart()
        Component.onCompleted: w.look()
    }
}
