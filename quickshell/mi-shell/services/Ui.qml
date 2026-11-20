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
    property bool code: false         // vista de código (Super+D)
    property bool locked: false       // pantalla de bloqueo (modules/Lock.qml)

    function closeAll() {
        chat = false; notes = false; control = false; overview = false; launcher = false; music = false; calendar = false; code = false;
    }
    // los "modales" (lanzador, vista de agentes, centro de control) cierran lo demás
    function toggle(name) {
        const was = root[name];
        if (name === "overview" || name === "launcher" || name === "control" || name === "music" || name === "calendar" || name === "code") closeAll();
        root[name] = !was;
    }
}
