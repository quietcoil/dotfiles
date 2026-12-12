// Settings — what you change in the settings panel (Super+I), saved to
// ~/.local/state/quickshell/by-shell/…/settings.json. Theme.qml and Config.qml read from here;
// delete the file and everything goes back to the defaults below.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")

    // accents that fit the palette (black + gray + a single color)
    readonly property var accents: [
        { name: "EVA RED",    color: "#d71921" },
        { name: "UNIT-00",    color: "#2f7de1" },
        { name: "UNIT-02",    color: "#e8501c" },
        { name: "NERV GREEN", color: "#7fb03a" },
        { name: "PURPLE",     color: "#8a4fd8" },
        { name: "AMBER",      color: "#e2a82f" }
    ]

    // ── values (with their defaults) ──
    property alias accent: a.accent
    property alias wallpaper: a.wallpaper
    property alias dockApps: a.dockApps
    property alias nightTemp: a.nightTemp
    property alias weatherLocation: a.weatherLocation
    property alias clockSeconds: a.clockSeconds
    property alias showSensors: a.showSensors
    property alias notifDays: a.notifDays          // days the notification history is kept

    function reset() {
        a.accent = "#d71921";
        a.wallpaper = home + "/.local/share/wallpapers/EVA-01.jpg";
        a.dockApps = ["kitty"];
        a.nightTemp = 4000;
        a.weatherLocation = "";
        a.clockSeconds = true;
        a.showSensors = true;
        a.notifDays = 7;
    }

    FileView {
        id: file
        path: Quickshell.statePath("settings.json")
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()            // every change saves itself
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter(); root.ready = true; }
        // ready: the file has been read. Changes before this are the load, not something you picked
        onLoaded: Qt.callLater(() => root.ready = true)
        printErrors: false

        JsonAdapter {
            id: a
            property string accent: "#d71921"
            property string wallpaper: root.home + "/.local/share/wallpapers/EVA-01.jpg"
            property var dockApps: ["kitty"]
            property int nightTemp: 4000
            property string weatherLocation: ""
            property bool clockSeconds: true
            property bool showSensors: true
            property int notifDays: 7
        }
    }

    // when a wallpaper is picked: make what it lacks (ASCII version for Super+W and the "printing" maps)
    // with wallpapers/tools/prepare.sh. When done, prepared goes up and the wallpaper reloads its maps
    property int prepared: 0
    property bool ready: false
    // (the path is set here, not with a binding on command: the binding could update AFTER the
    //  process started, which then prepared the previous wallpaper)
    onWallpaperChanged: {
        prep.running = false;
        prep.command = ["sh", "-c", 'sh "$(readlink -f "$2/../../wallpapers/tools/prepare.sh")" "$1"', "sh", root.wallpaper, Quickshell.shellDir];
        prep.running = true;
    }
    Process {
        id: prep
        onExited: root.prepared++
    }

    // the accent in Hyprland too (active window border) and in kitty (cursor, selection,
    // active tab, border: ~/.config/kitty/mi-shell-accent.conf, included at the end of kitty.conf).
    // kitty reloads on USR1, only if the color really changed
    onAccentChanged: applyAccent()
    function applyAccent() {
        Quickshell.execDetached(["hyprctl", "eval",
            'hl.config({ general = { col = { active_border = "rgba(' + accent.replace("#", "") + 'ff)" } } })']);
        Quickshell.execDetached(["sh", "-c",
            'f="$HOME/.config/kitty/mi-shell-accent.conf"; ' +
            'new=$(printf "# written by mi-shell (Settings.qml) when the accent changes\\ncursor %s\\nselection_background %s\\nactive_tab_background %s\\nactive_border_color %s\\n" "$1" "$1" "$1" "$1"); ' +
            '[ "$(cat "$f" 2>/dev/null)" = "$new" ] && exit 0; printf "%s\\n" "$new" > "$f"; pkill -USR1 -x kitty; exit 0',
            "sh", accent]);
    }
}
