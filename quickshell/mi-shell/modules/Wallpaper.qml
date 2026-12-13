// Wallpaper — drawn by glyphcast (github.com/quietcoil/glyphcast), a separate program: the
// wallpaper and its ASCII version, and the "printing" between them, like a 3D printer:
//   1. the outline: contours are traced line by line
//   2. the fill: grows outward from those lines, in rings and in the same order
//   (in ASCII, character by character, as if a terminal typed it)
//   with the accent color on the drawing front, cooling down like phosphor
// mi-shell only starts it and passes on what changes: Super+W (ipc call wallpaper toggle),
// the wallpaper picked in Settings, the accent. glyphcast remembers the mode.
// Without glyphcast installed: the plain wallpaper, no ASCII.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

Scope {
    id: root
    property bool checked: false
    property bool available: false
    property bool started: false

    // commands go through a Process, one at a time (each answers in milliseconds)
    property var queue: []
    function send(args) { queue.push(args); pump(); }
    function pump() {
        if (cmd.running || launch.running || queue.length === 0) return;
        cmd.args = queue.shift();
        cmd.command = [Config.glyphcast].concat(cmd.args);
        cmd.running = true;
    }
    // if it isn't running (killed, crashed): start it again and retry. Starting it already
    // syncs the wallpaper and accent, so only a mode change needs repeating
    property int relaunches: 0
    Process {
        id: cmd
        property var args: []
        onExited: code => {
            if (code === 0) {
                root.relaunches = 0;
            } else if (root.relaunches < 3) {
                root.relaunches++;
                if (["toggle", "ascii", "normal", "redraw"].includes(cmd.args[0])) root.queue.unshift(cmd.args);
                launch.running = true;
                return;
            }
            root.pump();
        }
    }

    Process {
        running: true
        command: ["test", "-x", Config.glyphcast]
        onExited: code => {
            root.available = code === 0;
            root.checked = true;
            root.start();
        }
    }

    // once Settings has read the wallpaper (before that it's the default one): start it if it
    // isn't running, in its own session (setsid) so it outlives the shell and its reloads; if
    // it is, bring it up to date (a wallpaper it already shows is not printed again)
    function start() {
        if (started || !available || !Settings.ready) return;
        started = true;
        launch.running = true;
    }
    Process {
        id: launch
        command: ["sh", "-c",
            '"$0" status >/dev/null 2>&1 && exit 0; ' +
            'setsid -f "$0" daemon "$1" --accent "$2" --draw-ms "$3" </dev/null >/dev/null 2>&1; ' +
            // until it answers (up to 3 s), so the commands that follow don't find it missing
            'for i in $(seq 30); do sleep 0.1; "$0" status >/dev/null 2>&1 && exit 0; done; exit 1',
            Config.glyphcast, Config.wallpaper, Theme.accent.toString(), String(Config.wallpaperDrawMs)]
        onExited: {
            root.queue.unshift(["set", Config.wallpaper], ["accent", Theme.accent.toString()]);
            root.pump();
        }
    }
    Connections {
        target: Settings
        function onReadyChanged() { root.start(); }
    }

    Connections {
        target: Config
        function onWallpaperChanged() { if (root.started) root.send(["set", Config.wallpaper]); }
    }
    Connections {
        target: Theme
        function onAccentChanged() { if (root.started) root.send(["accent", Theme.accent.toString()]); }
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { root.send(["toggle"]); }
        function ascii(): void { root.send(["ascii"]); }
        function normal(): void { root.send(["normal"]); }
        // after updating glyphcast (install.sh calls it): the running one is the old binary
        function restart(): void { if (root.started) stop.running = true; }
    }
    Process {
        id: stop
        command: ["pkill", "-f", "^" + Config.glyphcast + " daemon "]
        onExited: launch.running = true
    }

    // fallback: no glyphcast, the plain wallpaper
    Variants {
        model: root.checked && !root.available ? Quickshell.screens : []
        PanelWindow {
            required property var modelData
            screen: modelData
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "mi-shell-wallpaper"
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: Theme.bg
            Image {
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                source: "file://" + Config.wallpaper
            }
        }
    }
}
