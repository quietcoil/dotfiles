// Ipc — órdenes desde fuera:  qs -c mi-shell ipc call ui <función>
// (los atajos de Hyprland las usan)
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Scope {      // objetivos: "ui", "osd" y "toggle"
IpcHandler {
    target: "ui"
    function chat(): void { Ui.toggle("chat"); }
    function notes(): void { Ui.toggle("notes"); }
    function control(): void { Ui.toggle("control"); }
    function overview(): void { Ui.toggle("overview"); }
    function launcher(): void { Ui.toggle("launcher"); }
    function music(): void { Ui.toggle("music"); }
    function calendar(): void { Ui.toggle("calendar"); }
    function help(): void { Ui.toggle("help"); }
    function settings(): void { Ui.toggle("settings"); }
    function record(): void { Recorder.toggle(); }
    function code(): void { Projects.dev(); }
    function lock(): void { Ui.closeAll(); Ui.locked = true; }
    function close(): void { Ui.closeAll(); }
    function dismiss(): void { Notifs.dismissAll(); }          // cerrar todas las notificaciones
}
// aviso en pantalla:  qs -c mi-shell ipc call osd brightness <0-100>   (scripts/brillo.sh)
IpcHandler {
    target: "osd"
    function brightness(percent: int): void { Ui.showBrightness(percent); }
}
// interruptores:  qs -c mi-shell ipc call toggle <dnd|caffeine|night|mic|game>
IpcHandler {
    target: "toggle"
    function dnd(): void { Notifs.setDnd(!Notifs.dnd); }
    function caffeine(): void { Extras.caffeine = !Extras.caffeine; }
    function night(): void { Extras.setNight(!Extras.night); }
    function mic(): void { Audio.toggleMic(); }
    function game(): void { Extras.setGame(!Extras.game); }
    function state(): string {
        return JSON.stringify({ dnd: Notifs.dnd, caffeine: Extras.caffeine, night: Extras.night, nightMissing: Extras.nightMissing,
                                mic: Audio.micMuted, game: Extras.game, popups: Notifs.popups.length, recording: Recorder.recording, recorderMissing: Recorder.missing,
                                updates: Updates.count, weather: Weather.ok ? Weather.temp + "° " + Weather.place : "" });
    }
}
}
