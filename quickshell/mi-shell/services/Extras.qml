// Extras — quick toggles in the control center:
//   caffeine:  the screen doesn't lock or turn off (Wayland idle inhibitor, in Bar.qml; hypridle
//              respects it). Not remembered across restarts, on purpose.
//   night:     night light (hyprsunset, temperature Config.nightTemp). Remembered across restarts.
//   game:      game mode (Super+Shift+G): Hyprland without animations, blur or transparency,
//              notifications muted (urgent ones only), no spectrum, no update checks, and the CPU
//              on the "performance" power profile (power-profiles-daemon) so the game, voice and a
//              stream don't fight over a slow core. Hyprland's previous values and the previous
//              power profile are saved to disk: if the shell restarts midway, it knows how to go back.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property bool caffeine: false
    property bool night: false
    property bool nightMissing: false        // hyprsunset not installed

    function setNight(on) { night = on; nightFile.setText(on ? "1" : "0"); }

    // ── game mode ──
    property bool game: false
    function setGame(on) {
        if (on === game) return;
        if (on) { game = true; gameOn.running = true; }
        else {
            game = false;
            // "animations blur active_opacity inactive_opacity power_profile" ("-": no power-profiles-daemon)
            const v = (gameFile.text() || "").trim().split(" ");
            const ok = v.length >= 4;
            Quickshell.execDetached(["hyprctl", "eval", "hl.config({ animations = { enabled = " + (ok ? v[0] : "true") + " }, "
                + "decoration = { blur = { enabled = " + (ok ? v[1] : "true") + " }, active_opacity = " + (ok ? v[2] : "0.97")
                + ", inactive_opacity = " + (ok ? v[3] : "0.90") + " } })"]);
            if (v.length === 5 && v[4] !== "-")
                Quickshell.execDetached(["powerprofilesctl", "set", v[4]]);
            gameFile.setText("");
        }
    }
    Process {
        id: gameOn
        command: ["sh", "-c",
            'g() { hyprctl getoption "$1" -j | jq -r "$2"; }; ' +
            'p=$(powerprofilesctl get 2>/dev/null) || p=-; ' +
            'echo "$(g animations:enabled .bool) $(g decoration:blur:enabled .bool) $(g decoration:active_opacity .float) $(g decoration:inactive_opacity .float) ${p:--}"; ' +
            'hyprctl eval "hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, active_opacity = 1.0, inactive_opacity = 1.0 } })" >/dev/null; ' +
            '[ "$p" = - ] || powerprofilesctl set performance >/dev/null 2>&1; true']
        stdout: StdioCollector { onStreamFinished: gameFile.setText(text.trim()) }
    }
    FileView {
        id: gameFile
        path: Quickshell.statePath("game")
        printErrors: false
        onLoaded: root.game = gameFile.text().trim() !== ""     // still in game mode when the shell restarted
    }

    Process {
        id: sunset
        running: root.night && !root.nightMissing
        command: ["hyprsunset", "-t", String(Config.nightTemp)]
        onExited: code => { if (code === 127) { root.nightMissing = true; root.night = false; } }
    }
    FileView {
        id: nightFile
        path: Quickshell.statePath("night")
        printErrors: false
        onLoaded: root.night = nightFile.text().trim() === "1"
    }
    Process {
        running: true
        command: ["sh", "-c", "command -v hyprsunset"]
        onExited: code => root.nightMissing = code !== 0
    }
}
