// Config.qml — ajustes personales.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property string home: Quickshell.env("HOME")

    // fondo de pantalla
    // fondo: dos versiones; Super+W cambia entre ellas "imprimiéndolas" (modules/Wallpaper.qml)
    //   alternativa ASCII:  wallpapers/tools/ascii_wallpaper.py
    //   orden de dibujo:    wallpapers/tools/print_order.py  (la rejilla que imprime ascii_wallpaper.py)
    readonly property string wallpaper:      Settings.wallpaper                  // se elige en Ajustes (Super+I)
    // la versión ASCII de cada fondo va a su lado: EVA-01.jpg → EVA-01-ascii.png (Settings la crea si falta)
    readonly property string wallpaperAlt:   wallpaper.replace(/\.[^.\/]+$/, "") + "-ascii.png"
    // orden de "impresión" de cada versión (lo crea wallpapers/tools/preparar.sh en la caché);
    // si aún no existe, Wallpaper.qml usa el genérico de assets/wallpaper/
    readonly property string wallpaperCache: (Quickshell.env("XDG_CACHE_HOME") || home + "/.cache") + "/mi-shell/wallpaper/"
    function wallpaperOrder(ascii) {
        return wallpaperCache + wallpaper.replace(/^.*\//, "").replace(/\.[^.]+$/, "") + (ascii ? "-ascii.png" : "-lines.png");
    }
    readonly property int wallpaperDrawMs: 4000       // duración de la "impresión" (contorno + relleno)

    // dock: apps fijas (id del .desktop + texto para reconocer su ventana por appId).
    // Las apps abiertas que no estén aquí aparecen también, a la derecha de la línea.
    // Iconos: tema YAMIS-Nothing (scripts/tema-iconos.sh); los que no estén, en blanco y negro.
    // Se editan en Ajustes (Super+I). "match" sale de la clase de ventana del .desktop o, si no
    // la tiene, de la última parte de su id (org.kde.dolphin → dolphin).
    // .desktop de una app por su id (o parecido: "helium" → helium-browser). Reactivo: se vuelve a
    // evaluar cuando Quickshell termina de cargar la lista de apps (byId solo, al arrancar, da null)
    function entry(id) {
        DesktopEntries.applications.values;
        return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
    }
    readonly property var dockApps: Settings.dockApps.map(id => {
        const e = entry(id);
        const m = (e && e.startupClass) || id.split(".").pop();
        return { id: id, match: m.toLowerCase() };
    })

    // escritorio de desarrollo (Super+D): su número y la carpeta de proyectos
    readonly property int codeWorkspace: 5
    readonly property string projectsDir: home + "/Projects"

    // vault de notas: una carpeta con un .md por nota (compatible con Obsidian)
    readonly property string notesDir: home + "/Documents/notas"

    // chat IA
    readonly property string claudeSystemPrompt: "You are a quick assistant living in the desktop bar, used for fast lookups. Be brief and direct. Search the web when the answer may be recent or you are not sure; otherwise answer directly. Cite sources as short links. Reply in the language the user writes in. Use markdown only when it helps."
    readonly property string localModel: "qwen2.5:7b"                  // modelo de Ollama (general, buen español)
    readonly property string localUrl: "http://127.0.0.1:11434/api/chat"
    readonly property string localKeepAlive: "5m"                     // tras esto sin usarlo, sale de la VRAM (y al abrir un juego, al momento)

    // monitor del sistema (clic en los sensores de la barra, MONITOR en el centro de control):
    // el primero que esté instalado; si no hay ninguno, btop (o top) en la terminal
    function openMonitor() {
        Quickshell.execDetached(["sh", "-c",
            "for m in plasma-systemmonitor gnome-system-monitor missioncenter; do command -v $m >/dev/null && exec $m; done; " +
            "command -v btop >/dev/null && exec kitty --title btop btop; exec kitty --title top top"]);
    }

    // música: la app que se abre desde el panel (y la que manda en la barra)
    readonly property string musicApp: "spotify-launcher"

    // luz nocturna (hyprsunset): temperatura de color en K (más bajo = más cálido)
    readonly property int nightTemp: Settings.nightTemp
    // tiempo (wttr.in): ciudad, o vacío = la de tu IP
    readonly property string weatherLocation: Settings.weatherLocation

    // umbrales: temperatura (°C) y RAM (%) -> [alto, crítico]
    readonly property var ramUse: [75, 90]
    readonly property var cpuTemp: [70, 85]
    readonly property var gpuTemp: [75, 87]
}
