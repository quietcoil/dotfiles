// Media — current player (MPRIS, Spotify first), progress, cover art and spectrum (cava).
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
    // length in s; 0 if unknown or a live stream (Twitch and friends send a huge number)
    readonly property real length: player && player.lengthSupported && player.length > 0 && player.length < 86400 ? player.length : 0

    // position: MPRIS doesn't notify it, so it's re-read every second while playing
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

    // open the app / search Spotify (the app opens spotify:search:… links)
    function openApp() {
        if (player && player.canRaise) { player.raise(); return; }
        const e = Config.entry(Config.musicApp);
        if (e) e.execute();
    }
    function search(q) {
        q = q.trim();
        if (q === "") return;
        Quickshell.execDetached(["xdg-open", "spotify:search:" + encodeURIComponent(q)]);
    }

    // song change (for the "now listening to" card)
    signal trackChanged()
    property string _last: ""
    onTitleChanged: {
        const key = title + "\u0001" + artist;
        if (title !== "" && key !== _last) { _last = key; trackChanged(); }
    }

    // ── spectrum: 0..1 per bar; empty if cava is missing or nothing plays ──
    property var bars: []
    readonly property int barCount: 14   // = "bars" in cava.conf
    readonly property int barFps: 20     // = "framerate" in cava.conf
    // number of cava frames received: the bar turns its vinyl with this, in step with the
    // spectrum, instead of with a 60 fps animation (which made the bar and its blur redraw
    // 60 times a second while something played)
    property int frame: 0
    property bool cavaMissing: false
    property real peak: 60
    Process {
        id: cava
        running: root.playing && !root.cavaMissing && !Extras.game      // no spectrum in game mode
        command: ["cava", "-p", Quickshell.shellDir + "/cava.conf"]
        stdout: SplitParser {
            onRead: data => {
                const v = data.split(";").filter(s => s.length > 0).map(n => parseInt(n));
                // adaptive peak: rises at once, falls 1.5 % per frame (≈ 2 s half-life),
                // with a floor so silence isn't amplified into full bars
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
