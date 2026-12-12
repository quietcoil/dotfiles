// Wallpaper — the wallpaper, with two modes: normal and alternative (ASCII art).
// Super+W  (qs -c mi-shell ipc call wallpaper toggle) switches between them by "printing" them,
// like a 3D printer (shaders/print.frag):
//   1. the outline: contours are traced line by line
//   2. the fill: grows outward from those lines, in rings and in the same order
//   (in ASCII, character by character, as if a terminal typed it)
//   with a red "nozzle" on the drawing front (in ASCII, a red cursor)
// The chosen mode is saved and remembered across restarts.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

Scope {
    id: root
    property bool dots: true          // current mode: true = alternative (ASCII)
    property bool loaded: false

    // mode saved in ~/.local/state/quickshell/…/wallpaper-mode
    FileView {
        id: state
        path: Quickshell.statePath("wallpaper-mode")
        printErrors: false
        onLoaded: { root.dots = state.text().trim() !== "normal"; root.loaded = true; }
        onLoadFailed: root.loaded = true
    }

    // a new wallpaper picked in Settings: its normal version is printed (the ASCII one may not exist yet).
    // Here and not per screen: with several monitors, each would call toggle() and they'd cancel out
    signal redraw()
    Connections {
        target: Config
        // only after the saved mode loads: at startup, Settings "changes" the wallpaper when it reads
        // its file, and writing the mode mid-read cancelled the read (loaded never came: black screen)
        function onWallpaperChanged() { if (!root.loaded || !Settings.ready) return; if (root.dots) root.toggle(); else root.redraw(); }
    }

    function toggle() {
        root.dots = !root.dots;
        state.setText(root.dots ? "alt" : "normal");
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { root.toggle(); }
        function ascii(): void { if (!root.dots) root.toggle(); }
        function normal(): void { if (root.dots) root.toggle(); }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "mi-shell-wallpaper"
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: Theme.bg

            function src(d) { return "file://" + (d ? Config.wallpaperAlt : Config.wallpaper); }

            // bottom layer: what's already drawn
            Image {
                id: base
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: false        // already cached ("next" loaded it): instant swap, no flicker
                // set at startup and when each drawing ends (meanwhile, the old image stays)
                Component.onCompleted: if (root.loaded) source = win.src(root.dots)
                // no ASCII version (not made yet, or python-numpy/pillow missing): the normal one
                onStatusChanged: if (status === Image.Error && root.dots) source = win.src(false)
            }

            // top layer: the new image, "printed" by the shader
            Image {
                id: next
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
                onStatusChanged: {
                    // the ASCII version doesn't exist: go back to the normal wallpaper instead of black
                    if (status === Image.Error && root.dots) { root.dots = false; return; }
                    win.tryStart();
                }
            }
            Image {
                id: orderImg                     // outline order (wallpapers/tools/print_order.py)
                anchors.fill: parent
                fillMode: Image.Stretch
                smooth: false                    // no interpolation! each pixel stores a number
                cache: false                     // re-read if the textures are regenerated
                mipmap: false
                visible: false
                // THIS wallpaper's map; if it isn't made yet, the generic one in assets/
                property bool fallback: false
                onStatusChanged: {
                    if (status === Image.Error && !fallback) {
                        fallback = true;
                        source = "file://" + Quickshell.shellDir + "/assets/wallpaper/" + (root.dots ? "order-ascii.png" : "order-lines.png");
                    } else win.tryStart();
                }
            }
            ShaderEffect {
                id: printer
                anchors.fill: parent
                visible: drawAnim.running
                property var source: next
                property var order: orderImg
                property real progress: 0
                property real outlineShare: 0.35
                property color accent: Theme.accent
                fragmentShader: Qt.resolvedUrl("../shaders/print.qsb")
            }

            NumberAnimation {
                id: drawAnim
                target: printer
                property: "progress"
                from: 0
                to: 1
                duration: Config.wallpaperDrawMs
                easing.type: Easing.Linear       // constant speed, like a machine
                onFinished: base.source = next.source
            }

            // start drawing once the new image and the mask are loaded
            property bool pending: false
            function tryStart() {
                if (pending && next.status === Image.Ready && orderImg.status === Image.Ready) {
                    pending = false;
                    printer.progress = 0;
                    drawAnim.restart();
                }
            }

            // draw ("print") the right version of the current wallpaper
            function draw() {
                if (!root.loaded) return;
                if (drawAnim.running) { drawAnim.stop(); base.source = next.source; }   // switched midway: finish the previous one
                pending = true;
                next.source = src(root.dots);
                orderImg.fallback = false;
                orderImg.source = "";
                orderImg.source = "file://" + Config.wallpaperOrder(root.dots);
                tryStart();
            }
            Connections {
                target: root
                function onLoadedChanged() { if (root.loaded) base.source = win.src(root.dots); }
                function onDotsChanged() { win.draw(); }
                function onRedraw() { win.draw(); }
            }

        }
    }
}
