// Config.qml — personal settings.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property string home: Quickshell.env("HOME")

    // wallpaper: two versions; Super+W switches between them by "printing" them (modules/Wallpaper.qml)
    //   ASCII version:  wallpapers/tools/ascii_wallpaper.py
    //   drawing order:  wallpapers/tools/print_order.py  (the grid ascii_wallpaper.py prints)
    readonly property string wallpaper:      Settings.wallpaper                  // picked in Settings (Super+I)
    // each wallpaper's ASCII version sits next to it: EVA-01.jpg → EVA-01-ascii.png (Settings makes it if missing)
    readonly property string wallpaperAlt:   wallpaper.replace(/\.[^.\/]+$/, "") + "-ascii.png"
    // "printing" order of each version (made by wallpapers/tools/prepare.sh in the cache);
    // until it exists, Wallpaper.qml uses the generic one in assets/wallpaper/
    readonly property string wallpaperCache: (Quickshell.env("XDG_CACHE_HOME") || home + "/.cache") + "/mi-shell/wallpaper/"
    function wallpaperOrder(ascii) {
        return wallpaperCache + wallpaper.replace(/^.*\//, "").replace(/\.[^.]+$/, "") + (ascii ? "-ascii.png" : "-lines.png");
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
