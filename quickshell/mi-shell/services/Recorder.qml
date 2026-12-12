// Recorder — grabar la pantalla con wf-recorder (con NVIDIA, su codificador h264_nvenc; si no, libx264) y el
// sonido que suena (monitor de la salida por defecto). Se guarda en ~/Videos/Grabaciones.
// Al parar: aviso con la ruta. Super+Shift+R o el interruptor del centro de control.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool missing: false
    readonly property bool recording: rec.running
    property int seconds: 0
    property string file: ""
    readonly property string dir: (Quickshell.env("XDG_VIDEOS_DIR") || Quickshell.env("HOME") + "/Videos") + "/Grabaciones"

    function toggle() { if (recording) stop(); else start(); }
    function start() {
        if (missing || recording) return;
        file = dir + "/" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mp4";
        seconds = 0;
        // sonido del escritorio: monitor de la salida por defecto (pactl la da por nombre)
        rec.command = ["sh", "-c", 'mkdir -p "$1" || exit 1; c=libx264; command -v nvidia-smi >/dev/null && c=h264_nvenc; exec wf-recorder -c "$c" ' +
                       '--audio="$(pactl get-default-sink).monitor" -f "$2"', "sh", dir, file];
        rec.running = true;
    }
    function stop() { if (recording) rec.signal(2); }      // SIGINT: wf-recorder cierra bien el archivo

    Process {
        id: rec
        stderr: StdioCollector { id: recErr }
        onExited: code => {
            if (code === 127) { root.missing = true; return; }
            if (root.seconds < 1) {
                Quickshell.execDetached(["notify-send", "-a", "Recorder", "-u", "critical", "RECORDING FAILED",
                                         recErr.text.trim().split("\n").slice(-3).join("\n")]);
                return;
            }
            // clic en el aviso = abrir el vídeo; "FOLDER" = abrir la carpeta
            Quickshell.execDetached(["sh", "-c",
                'a=$(notify-send -w -a Recorder -i video-x-generic -A default=Open -A folder=FOLDER "RECORDING SAVED" "$2"); ' +
                'case "$a" in default) xdg-open "$1" ;; folder) xdg-open "$(dirname "$1")" ;; esac',
                "sh", root.file, root.file.replace(Quickshell.env("HOME"), "~") + "\n" + root.fmt(root.seconds)]);
        }
    }
    Timer { interval: 1000; repeat: true; running: root.recording; onTriggered: root.seconds++ }
    function fmt(s) { return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2); }

    Process {
        running: true
        command: ["sh", "-c", "command -v wf-recorder"]
        onExited: code => root.missing = code !== 0
    }
}
