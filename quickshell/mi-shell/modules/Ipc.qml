// Ipc — órdenes desde fuera:  qs -c mi-shell ipc call ui <función>
// (los atajos de Hyprland las usan)
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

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
    function code(): void { Projects.dev(); }
    function lock(): void { Ui.closeAll(); Ui.locked = true; }
    function close(): void { Ui.closeAll(); }
}
