// Extras — interruptores rápidos del centro de control:
//   caffeine:  la pantalla no se bloquea ni se apaga (inhibidor de inactividad de Wayland, en Bar.qml;
//              hypridle lo respeta). No se recuerda al reiniciar, a propósito.
//   night:     luz nocturna (hyprsunset, temperatura Config.nightTemp). Se recuerda al reiniciar.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property bool caffeine: false
    property bool night: false
    property bool nightMissing: false        // hyprsunset no instalado

    function setNight(on) { night = on; nightFile.setText(on ? "1" : "0"); }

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
