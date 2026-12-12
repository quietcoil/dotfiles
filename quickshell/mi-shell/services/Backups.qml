// Backups — estado de las copias de btrbk (/etc/btrbk/btrbk.conf → /mnt/backups, en el HDD).
//  last:   cuándo se hizo la última copia (la instantánea más nueva en el destino)
//  count:  instantáneas guardadas · free: espacio libre en el disco de copias
//  failed: la última ejecución de btrbk.service falló · next: próxima ejecución (btrbk.timer)
//  stale:  más de 2 días sin copia → aviso en la barra y una notificación (una vez al día como mucho)
//  enabled: solo si btrbk está configurado (/etc/btrbk/btrbk.conf); sin él, ni aviso ni tarjeta
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string target: "/mnt/backups"
    property var last: null            // Date
    property int count: 0
    property string free: ""
    property bool failed: false
    property var next: null            // Date
    property bool ok: false            // se pudo leer el destino (¿disco montado?)
    readonly property bool stale: ok && last !== null && Date.now() - last.getTime() > 2 * 86400000
    property bool enabled: false       // hay btrbk configurado
    readonly property bool problem: enabled && (failed || stale || (checked && !ok))
    property bool checked: false

    function refresh() { proc.running = true; }

    Process {
        id: proc
        command: ["sh", "-c",
            '[ -f /etc/btrbk/btrbk.conf ] || { echo NONE; exit 0; }; t="$1"; ' +
            'if [ -d "$t" ]; then echo "OK"; ls -1 "$t" | grep -E "^@.*\\.[0-9]{8}T[0-9]{4}$" | sed "s/.*\\.//" | sort | tail -1; ' +
            '  ls -1 "$t" | grep -cE "^@.*\\.[0-9]{8}T[0-9]{4}$"; df -h --output=avail "$t" | tail -1 | tr -d " "; else echo "NO"; fi; ' +
            'systemctl show btrbk.service -p Result --value; ' +
            'n=$(systemctl show btrbk.timer -p NextElapseUSecRealtime --value); [ -n "$n" ] && date -d "$n" +%s || echo 0',
            "sh", root.target]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n");
                root.checked = true;
                root.enabled = l[0] !== "NONE";
                if (!root.enabled) return;
                root.ok = l[0] === "OK";
                let i = 1;
                if (root.ok) {
                    const m = (l[i++] || "").match(/^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})$/);
                    root.last = m ? new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5]) : null;
                    root.count = parseInt(l[i++]) || 0;
                    root.free = l[i++] || "";
                }
                root.failed = (l[i++] || "") === "failed";
                const n = parseInt(l[i++]) || 0;
                root.next = n > 0 ? new Date(n * 1000) : null;
                root.warnIfNeeded();
            }
        }
    }
    Timer { interval: 10 * 60 * 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.refresh() }

    // avisar una vez al día como mucho (se recuerda el día del último aviso)
    function warnIfNeeded() {
        if (!problem) return;
        const today = new Date().toDateString();
        if ((warned.text() || "").trim() === today) return;
        warned.setText(today);
        Quickshell.execDetached(["notify-send", "-a", "Backups", "-i", "drive-harddisk", "-u", "critical",
            failed ? "BACKUP FAILED" : !ok ? "BACKUP DISK MISSING" : "NO BACKUP IN " + Math.floor((Date.now() - last.getTime()) / 86400000) + " DAYS",
            failed ? "The last btrbk run failed · journalctl -u btrbk" : !ok ? root.target + " is not mounted" : "Last one: " + Qt.formatDateTime(last, "dd MMM HH:mm")]);
    }
    FileView { id: warned; path: Quickshell.statePath("backup-warned"); printErrors: false }

    // "hace 3 h" / "hace 2 días"
    function ago(d) {
        if (!d) return "never";
        const s = (Date.now() - d.getTime()) / 1000;
        if (s < 3600) return Math.max(1, Math.floor(s / 60)) + " min ago";
        if (s < 86400) return Math.floor(s / 3600) + " h ago";
        return Math.floor(s / 86400) + (s < 172800 ? " day ago" : " days ago");
    }
}
