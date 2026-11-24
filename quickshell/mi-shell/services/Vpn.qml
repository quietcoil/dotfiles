// Vpn — conexiones VPN/WireGuard de NetworkManager vía nmcli.
// Se refresca al abrir el panel de control y cada pocos segundos mientras está abierto.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root
    // [{ name, type, active }]
    property var list: []
    property string busy: ""            // nombre de la conexión que se está (des)activando
    readonly property bool anyActive: list.some(c => c.active)

    function refresh() { if (!listProc.running) listProc.running = true; }

    function toggle(c) {
        if (busy) return;
        busy = c.name;
        toggleProc.command = ["nmcli", "connection", c.active ? "down" : "up", "id", c.name];
        toggleProc.running = true;
    }

    Process {
        id: listProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE,DEVICE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.list = text.split("\n").filter(l => l).map(l => {
                    // nmcli -t escapa ":" como "\:" dentro de los campos
                    const f = l.replace(/\\:/g, "\u0001").split(":").map(s => s.replace(/\u0001/g, ":"));
                    return { name: f[0], type: f[1], active: !!f[2] };
                }).filter(c => c.type === "wireguard" || c.type === "vpn");
            }
        }
    }

    Process {
        id: toggleProc
        onExited: { root.busy = ""; root.refresh(); }
    }

    Timer {
        interval: 4000
        repeat: true
        running: Ui.control
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
