// Media — reproductor actual (MPRIS, prioriza Spotify), progreso, carátula y espectro (cava).
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs

Singleton {
    id: root

    readonly property var players: Mpris.players.values
    readonly property MprisPlayer player: {
        const ps = root.players;
        return ps.find(p => (p.identity || "").toLowerCase().includes("spotify"))
            ?? ps.find(p => p.isPlaying)
            ?? ps[0] ?? null;
    }
    readonly property bool playing: player !== null && player.isPlaying
    readonly property string title: player ? (player.trackTitle || "") : ""
    readonly property string artist: player ? (player.trackArtist || "") : ""
    readonly property string album: player ? (player.trackAlbum || "") : ""
    readonly property string art: player ? (player.trackArtUrl || "") : ""
    // duración en s; 0 si no se sabe o es un directo (Twitch y compañía mandan un número gigante)
    readonly property real length: player && player.lengthSupported && player.length > 0 && player.length < 86400 ? player.length : 0

    // posición: MPRIS no la avisa sola, se relee cada segundo mientras suena
    property real position: 0
    Timer {
        running: root.player !== null
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.position = root.player && root.player.positionSupported ? root.player.position : 0
    }
    function seek(fraction) {
        if (player && player.canSeek && length > 0) { player.position = fraction * length; position = player.position; }
    }
    function fmt(s) {
        s = Math.max(0, Math.floor(s));
        return Math.floor(s / 60) + ":" + ("0" + (s % 60)).slice(-2);
    }

    // abrir la app / buscar en Spotify (spotify:search:… lo abre la app)
    function openApp() {
        if (player && player.canRaise) { player.raise(); return; }
        const e = DesktopEntries.byId(Config.musicApp);
        if (e) e.execute();
    }
    function search(q) {
        q = q.trim();
        if (q === "") return;
        Quickshell.execDetached(["xdg-open", "spotify:search:" + encodeURIComponent(q)]);
    }

    // cambio de canción (para el aviso "now listening to")
    signal trackChanged()
    property string _last: ""
    onTitleChanged: {
        const key = title + "\u0001" + artist;
        if (title !== "" && key !== _last) { _last = key; trackChanged(); }
    }

    // ── espectro: 0..1 por barra; vacío si cava no está o no suena nada ──
    property var bars: []
    readonly property int barCount: 14   // = "bars" de cava.conf
    readonly property int barFps: 20     // = "framerate" de cava.conf
    // nº de fotogramas de cava recibidos: la barra gira su vinilo con esto, al mismo ritmo que el
    // espectro, en vez de con una animación a 60 fps (que obligaba a redibujar la barra y su
    // desenfoque 60 veces por segundo mientras sonaba algo)
    property int frame: 0
    property bool cavaMissing: false
    property real peak: 60
    Process {
        id: cava
        running: root.playing && !root.cavaMissing && !Extras.game      // en modo juego, nada de espectro
        command: ["cava", "-p", Quickshell.shellDir + "/cava.conf"]
        stdout: SplitParser {
            onRead: data => {
                const v = data.split(";").filter(s => s.length > 0).map(n => parseInt(n));
                // pico adaptativo: sube al instante, baja un 1,5 % por fotograma (≈ media vida de 2 s),
                // con un suelo para que el silencio no se amplifique a barras llenas
                root.peak = Math.max(60, Math.max(...v, root.peak * 0.985));
                root.bars = v.map(n => Math.min(1, n / root.peak));
                root.frame++;
            }
        }
        onExited: (code, status) => {
            root.bars = [];
            root.peak = 60;
            if (code === 127) root.cavaMissing = true;
        }
    }
    Process {
        id: probe
        running: true
        command: ["sh", "-c", "command -v cava"]
        onExited: code => root.cavaMissing = code !== 0
    }
}
