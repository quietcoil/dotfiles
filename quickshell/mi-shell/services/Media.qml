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
    readonly property real length: player && player.lengthSupported ? player.length : 0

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
    property bool cavaMissing: false
    Process {
        id: cava
        running: root.playing && !root.cavaMissing
        command: ["cava", "-p", Quickshell.shellDir + "/cava.conf"]
        stdout: SplitParser {
            onRead: data => {
                root.bars = data.split(";").filter(s => s.length > 0).map(n => parseInt(n) / 8);
            }
        }
        onExited: (code, status) => {
            root.bars = [];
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
