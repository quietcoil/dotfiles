// Config.qml — personal settings.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property string home: Quickshell.env("HOME")

    // wallpaper: two versions, the image and its ASCII art; Super+W switches between them by
    // "printing" them. Drawn by glyphcast (modules/Wallpaper.qml), a separate program
    readonly property string glyphcast:      home + "/.local/bin/glyphcast"     // install.sh puts it there
    readonly property string wallpaper:      Settings.wallpaper                  // picked in Settings (Super+I)
    // the ASCII version as an image, for the lock screen (Settings makes it with glyphcast render)
    readonly property string wallpaperAlt:   asciiFor(wallpaper)
    function asciiFor(path) {
        return (Quickshell.env("XDG_CACHE_HOME") || home + "/.cache") + "/mi-shell/lock/" + path.replace(/^.*\//, "").replace(/\.[^.]+$/, "") + ".png";
    }
    readonly property int wallpaperDrawMs: 4000       // how long the "printing" takes (outline + fill)

    // dock: pinned apps (.desktop id + text to recognize its window by appId).
    // Open apps that aren't pinned show up too, right of the divider.
    // Icons: the YAMIS-Nothing theme (scripts/icon-theme.sh); the ones it lacks, in black and white.
    // Edited in Settings (Super+I). "match" comes from the .desktop's window class or, if it has
    // none, from the last part of its id (org.kde.dolphin → dolphin).
    // An app's .desktop entry by id (or close to it: "helium" → helium-browser). Reactive: re-evaluated
    // when Quickshell finishes loading the app list (byId alone, at startup, gives null)
    function entry(id) {
        DesktopEntries.applications.values;
        return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
    }
    readonly property var dockApps: Settings.dockApps.map(id => {
        const e = entry(id);
        const m = (e && e.startupClass) || id.split(".").pop();
        return { id: id, match: m.toLowerCase() };
    })

    // dev workspace (Super+D): its number and the projects folder
    readonly property int codeWorkspace: 5
    readonly property string projectsDir: home + "/Projects"

    // notes vault: a folder with one .md per note (Obsidian-compatible)
    readonly property string notesDir: home + "/Documents/Notes"

    // AI chat
    readonly property string claudeSystemPrompt: "You are a quick assistant living in the desktop bar, used for fast lookups. Be brief and direct. Search the web when the answer may be recent or you are not sure; otherwise answer directly. Cite sources as short links. Reply in the language the user writes in. Use markdown only when it helps."
    readonly property string localModel: "qwen2.5:7b"                  // Ollama model (general-purpose, multilingual)
    readonly property string localUrl: "http://127.0.0.1:11434/api/chat"
    readonly property string localKeepAlive: "5m"                     // unused this long, it leaves VRAM (and right away when a game starts)

    // system monitor (click on the bar's sensors, MONITOR in the control center):
    // the first one installed; if there's none, btop (or top) in the terminal
    function openMonitor() {
        Quickshell.execDetached(["sh", "-c",
            "for m in plasma-systemmonitor gnome-system-monitor missioncenter; do command -v $m >/dev/null && exec $m; done; " +
            "command -v btop >/dev/null && exec kitty --title btop btop; exec kitty --title top top"]);
    }

    // music: the app opened from the panel (and the one the bar prefers)
    readonly property string musicApp: "spotify-launcher"

    // night light (hyprsunset): color temperature in K (lower = warmer)
    readonly property int nightTemp: Settings.nightTemp
    // weather (wttr.in): a city, or empty = the one of your IP
    readonly property string weatherLocation: Settings.weatherLocation

    // thresholds: temperature (°C) and RAM (%) -> [high, critical]
    readonly property var ramUse: [75, 90]
    readonly property var cpuTemp: [70, 85]
    readonly property var gpuTemp: [75, 87]
}
