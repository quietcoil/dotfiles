// Ui — qué panel está abierto. Un único sitio para abrir/cerrar.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root
    property bool chat: false
    property bool notes: false
    property bool control: false
    property bool overview: false
    property bool launcher: false
    property bool music: false
    property bool calendar: false
    property bool code: false         // barra lateral del escritorio de desarrollo (Super+D)
    property bool locked: false       // pantalla de bloqueo (modules/Lock.qml)
    property bool help: false         // chuleta de atajos (Super+F1)
    property bool settings: false     // ajustes del shell (Super+I)

    // brillo de la pantalla (lo manda scripts/brillo.sh por IPC al pulsar las teclas de brillo)
    property int brightness: -1
    signal brightnessShown()
    function showBrightness(p) { brightness = p; brightnessShown(); }

    function closeAll() {
        chat = false; notes = false; control = false; overview = false; launcher = false; music = false; calendar = false; help = false; settings = false;
    }
    // los "modales" (lanzador, vista de agentes, centro de control) cierran lo demás
    function toggle(name) {
        const was = root[name];
        if (["overview", "launcher", "control", "music", "calendar", "help", "settings"].includes(name)) closeAll();
        root[name] = !was;
    }
}
