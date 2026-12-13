// Wallpaper — drawn by glyphcast (github.com/quietcoil/glyphcast), a separate program: the
// wallpaper and its ASCII version, and the "printing" between them, like a 3D printer:
//   1. the outline: contours are traced line by line
//   2. the fill: grows outward from those lines, in rings and in the same order
//   (in ASCII, character by character, as if a terminal typed it)
//   with a nozzle in the accent color on the drawing front (in ASCII, a cursor)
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

    function send(args) { Quickshell.execDetached([Config.glyphcast].concat(args)); }

    // start it if it isn't running (a second one exits by itself). Detached: it outlives
    // reloads of the shell, so reloading doesn't print the wallpaper again
    Process {
        running: true
        command: ["test", "-x", Config.glyphcast]
        onExited: code => {
            root.available = code === 0;
            root.checked = true;
            root.start();
        }
    }
    // once Settings has read the wallpaper (before that it's the default one)
    property bool started: false
    function start() {
        if (started || !available || !Settings.ready) return;
        started = true;
        send(["daemon", Config.wallpaper, "--accent", Theme.accent.toString(), "--draw-ms", String(Config.wallpaperDrawMs)]);
    }
    Connections {
        target: Settings
        function onReadyChanged() { root.start(); }
    }

    Connections {
        target: Config
        // only once Settings has read its file: at startup it "changes" the wallpaper while loading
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
