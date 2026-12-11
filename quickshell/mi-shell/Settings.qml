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
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter(); root.ready = true; }
        // ready: ya se leyó el archivo. Lo que cambie antes de esto es la carga, no algo que hayas elegido
        onLoaded: Qt.callLater(() => root.ready = true)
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

    // al elegir un fondo: crear lo que le falte (versión ASCII para Super+W y los mapas de "impresión")
    // con wallpapers/tools/preparar.sh. Al terminar sube prepared y el fondo recarga sus mapas
    property int prepared: 0
    property bool ready: false
    // (la ruta se pone aquí, no con un binding en command: el binding podía actualizarse DESPUÉS de
    //  arrancar el proceso, que entonces preparaba el fondo anterior)
    onWallpaperChanged: {
        prep.running = false;
        prep.command = ["sh", "-c", 'sh "$(readlink -f "$2/../../wallpapers/tools/preparar.sh")" "$1"', "sh", root.wallpaper, Quickshell.shellDir];
        prep.running = true;
    }
    Process {
        id: prep
        onExited: root.prepared++
    }

    // el acento también en Hyprland (borde de la ventana activa) y en kitty (cursor, selección,
    // pestaña activa, borde: ~/.config/kitty/mi-shell-accent.conf, incluido al final de kitty.conf).
    // kitty se recarga con USR1, solo si el color cambió de verdad
    onAccentChanged: applyAccent()
    function applyAccent() {
        Quickshell.execDetached(["hyprctl", "eval",
            'hl.config({ general = { col = { active_border = "rgba(' + accent.replace("#", "") + 'ff)" } } })']);
        Quickshell.execDetached(["sh", "-c",
            'f="$HOME/.config/kitty/mi-shell-accent.conf"; ' +
            'new=$(printf "# lo escribe mi-shell (Settings.qml) al cambiar el acento\\ncursor %s\\nselection_background %s\\nactive_tab_background %s\\nactive_border_color %s\\n" "$1" "$1" "$1" "$1"); ' +
            '[ "$(cat "$f" 2>/dev/null)" = "$new" ] && exit 0; printf "%s\\n" "$new" > "$f"; pkill -USR1 -x kitty; exit 0',
            "sh", accent]);
    }
}
