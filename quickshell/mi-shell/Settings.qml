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

    // when a wallpaper is picked: its ASCII version as an image, for the lock screen (the wallpaper
    // itself is drawn by glyphcast). Only if missing or older than glyphcast (a new version draws
    // differently); prepared goes up when done
    property int prepared: 0
    property bool ready: false
    // one at a time: if the wallpaper changes while one is being made (at startup it changes from
    // the default to yours right away), the next one starts when it ends
    onWallpaperChanged: if (!prep.running) prepare()
    function prepare() {
        prep.target = root.wallpaper;
        prep.command = ["sh", "-c", '[ -s "$3" ] && [ "$3" -nt "$1" ] || { [ -x "$1" ] && mkdir -p "$(dirname "$3")" && "$1" render "$2" "$3"; }; exit 0',
                        "sh", Config.glyphcast, root.wallpaper, Config.asciiFor(root.wallpaper)];
        prep.running = true;
    }
    Process {
        id: prep
        property string target
        onExited: { root.prepared++; if (target !== root.wallpaper) root.prepare(); else root.themeApps(); }
    }

    // Helium's and Vesktop's themes follow the accent and the wallpaper (its ASCII version, made
    // above): dotfiles/scripts/{helium,vesktop}-theme.py, which do nothing if neither changed.
    // Helium shows it the next time it starts, Vesktop at once. Only for the apps installed
    function themeApps() {
        Quickshell.execDetached(["sh", "-c",
            'command -v helium-browser >/dev/null && python3 -I "$1/helium-theme.py"; ' +
            'command -v vesktop >/dev/null && python3 -I "$1/vesktop-theme.py"; exit 0',
            "sh", Quickshell.shellDir + "/../../scripts"]);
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
        if (!prep.running) themeApps();
    }
}
