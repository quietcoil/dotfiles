// Ui — which panel is open. One place to open/close them.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root
    property bool chat: false
    property bool notes: false
    property bool control: false
    property bool overview: false
    property bool launcher: false
    property bool music: false
    property bool calendar: false
    property bool code: false         // side bar of the dev workspace (Super+D)
    property bool locked: false       // lock screen (modules/Lock.qml)
    property bool help: false         // shortcut cheat sheet (Super+H / Super+F1)
    property bool settings: false     // shell settings (Super+I)

    // screen brightness (sent over IPC by scripts/brightness.sh when a brightness key is pressed)
    property int brightness: -1
    signal brightnessShown()
    function showBrightness(p) { brightness = p; brightnessShown(); }

    function closeAll() {
        chat = false; notes = false; control = false; overview = false; launcher = false; music = false; calendar = false; help = false; settings = false;
    }
    // the "modal" ones (launcher, overview, control center…) close everything else
    function toggle(name) {
        const was = root[name];
        if (["overview", "launcher", "control", "music", "calendar", "help", "settings"].includes(name)) closeAll();
        root[name] = !was;
    }
}
