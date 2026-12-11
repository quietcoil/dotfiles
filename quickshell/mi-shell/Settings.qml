// Settings — lo que cambias desde el panel de ajustes (Super+I), guardado en
// ~/.local/state/quickshell/by-shell/…/settings.json. Theme.qml y Config.qml leen de aquí;
// si borras el archivo, vuelve todo a los valores por defecto de abajo.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")

    // acentos que encajan con la paleta (negro + gris + un solo color)
    readonly property var accents: [
        { name: "EVA RED",    color: "#d71921" },
        { name: "UNIT-00",    color: "#2f7de1" },
        { name: "UNIT-02",    color: "#e8501c" },
        { name: "NERV GREEN", color: "#7fb03a" },
        { name: "PURPLE",     color: "#8a4fd8" },
        { name: "AMBER",      color: "#e2a82f" }
    ]

    // ── valores (con sus valores por defecto) ──
    property alias accent: a.accent
    property alias wallpaper: a.wallpaper
    property alias dockApps: a.dockApps
    property alias nightTemp: a.nightTemp
    property alias weatherLocation: a.weatherLocation
    property alias clockSeconds: a.clockSeconds
    property alias showSensors: a.showSensors
    property alias notifDays: a.notifDays          // días que se guarda el historial de notificaciones

    function reset() {
        a.accent = "#d71921";
        a.wallpaper = home + "/.local/share/wallpapers/EVA-01.jpg";
        a.dockApps = ["org.kde.dolphin", "helium", "steam"];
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
        onAdapterUpdated: writeAdapter()            // cada cambio se guarda solo
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter(); }
        printErrors: false

        JsonAdapter {
            id: a
            property string accent: "#d71921"
            property string wallpaper: root.home + "/.local/share/wallpapers/EVA-01.jpg"
            property var dockApps: ["org.kde.dolphin", "helium", "steam"]
            property int nightTemp: 4000
            property string weatherLocation: ""
            property bool clockSeconds: true
            property bool showSensors: true
            property int notifDays: 7
        }
    }

    // al elegir un fondo sin versión ASCII (Super+W), crearla a su lado con wallpapers/tools/ascii_wallpaper.py
    onWallpaperChanged: asciiGen.running = true
    Process {
        id: asciiGen
        command: ["sh", "-c",
            'alt="${1%.*}-ascii.png"; [ -s "$alt" ] && exit 0; ' +
            'python3 "$(readlink -f "$2/../../wallpapers/tools/ascii_wallpaper.py")" "$1" "$alt" && ' +
            'notify-send -a Wallpaper -i "$alt" "ASCII version ready" "Super+W switches to it"',
            "sh", root.wallpaper, Quickshell.shellDir]
    }

    // el borde de la ventana activa de Hyprland sigue al acento
    onAccentChanged: Quickshell.execDetached(["hyprctl", "eval",
        'hl.config({ general = { col = { active_border = "rgba(' + accent.replace("#", "") + 'ff)" } } })'])
}
