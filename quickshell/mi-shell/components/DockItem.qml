// DockItem — one dock icon. Line under it: white = open, red = active window.
// Click: opens the app, or focuses its window (another click moves to that app's next window).
// Middle click: opens a new window. The label says how many windows it has.
import QtQuick
import Quickshell
import qs

Item {
    id: app
    property var entry: null          // DesktopEntry (may be null)
    property var windows: []          // this app's open windows (Toplevel)
    property string name: ""
    readonly property bool running: windows.length > 0
    readonly property bool active: windows.some(t => t.activated)
    width: 40
    height: 44

    Rectangle {
        anchors.fill: parent
        color: area.containsMouse ? Theme.surfaceHi : "transparent"
    }
    AppIcon {
        anchors.horizontalCenter: parent.horizontalCenter
        // on hover it rises a little and grows (no bounce); when pressed, it sinks
        y: area.pressed ? 5 : (area.containsMouse ? 0 : 4)
        scale: area.pressed ? 0.94 : (area.containsMouse ? 1.12 : 1)
        Behavior on y { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        size: 30
        icon: app.entry ? app.entry.icon : ""
        fallback: app.name
    }
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: app.active ? 20 : 8
        height: 2
        visible: app.running
        color: app.active ? Theme.accent : Theme.text
        Behavior on width { NumberAnimation { duration: Theme.animFast } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: m => {
            if (m.button === Qt.MiddleButton) { if (app.entry) app.entry.execute(); return; }   // another new window
            if (app.running) {
                const i = app.windows.findIndex(t => t.activated);
                app.windows[(i + 1) % app.windows.length].activate();
            } else if (app.entry) {
                app.entry.execute();
            }
        }
    }
    Label {
        visible: area.containsMouse
        anchors.bottom: parent.top
        anchors.bottomMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        text: (app.entry ? app.entry.name : app.name).toUpperCase() + (app.windows.length > 1 ? "  ·" + app.windows.length : "")
        font.pixelSize: Theme.fontSmall
    }
}
