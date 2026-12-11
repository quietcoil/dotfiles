// SysMon — temperatura y uso de CPU y GPU, y RAM (scripts/sysmon.sh, cada 2 s).
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root
    property int cpuTemp: 0
    property int cpuUse: 0
    property int gpuTemp: 0
    property int gpuUse: 0
    property int ramUsedMb: 0
    property int ramTotalMb: 1
    readonly property int ramUse: Math.round(100 * ramUsedMb / Math.max(1, ramTotalMb))

    // tiempo encendido ("3h 12m"), se relee cada minuto
    property string uptime: ""
    FileView {
        id: up
        path: "/proc/uptime"
        printErrors: false
        onLoaded: {
            const s = Math.floor(parseFloat(up.text()));
            const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
            root.uptime = (d ? d + "d " : "") + (d || h ? h + "h " : "") + m + "m";
        }
    }
    Timer { interval: 60000; repeat: true; running: true; onTriggered: up.reload() }

    // 0 = ok, 1 = alto, 2 = crítico
    function level(v, limits) { return v >= limits[1] ? 2 : (v >= limits[0] ? 1 : 0); }
    readonly property int cpuLevel: level(cpuTemp, Config.cpuTemp)
    readonly property int gpuLevel: level(gpuTemp, Config.gpuTemp)
    readonly property int ramLevel: level(ramUse, Config.ramUse)
    function word(l) { return ["OK", "HIGH", "CRIT"][l]; }
    function color(l) { return [Theme.ok, Theme.warn, Theme.accent][l]; }

    Process {
        running: true
        command: ["bash", Quickshell.shellDir + "/scripts/sysmon.sh"]
        stdout: SplitParser {
            onRead: line => {
                const v = line.trim().split(/\s+/).map(n => parseInt(n) || 0);
                if (v.length >= 6) {
                    root.cpuTemp = v[0]; root.cpuUse = v[1];
                    root.gpuTemp = v[2]; root.gpuUse = v[3];
                    root.ramUsedMb = v[4]; root.ramTotalMb = v[5];
                }
            }
        }
    }
}
