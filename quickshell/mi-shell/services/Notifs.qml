// Notifs — servidor de notificaciones de mi-shell, historial y "no molestar".
//  popups:  las que se ven ahora (modules/Notifications.qml)
//  history: copia de las últimas 50 (centro de control), aunque ya hayan caducado
//  dnd:     no molestar — solo pasan las urgentes; el resto va directo al historial.
//           Se recuerda al reiniciar.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    property var popups: []          // objetos Notification vivos
    property var history: []         // [{ key, app, summary, body, icon, image, time, critical }]
    property int unread: 0           // llegadas desde la última vez que abriste el centro de control
    property bool dnd: false

    function setDnd(on) { dnd = on; dndFile.setText(on ? "1" : "0"); }
    function clearHistory() { history = []; unread = 0; }
    function forget(key) { history = history.filter(h => h.key !== key); }
    function seen() { unread = 0; }
    function dismissAll() { for (const n of popups.slice()) n.dismiss(); }

    property int _seq: 0
    NotificationServer {
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: false
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            const critical = n.urgency === NotificationUrgency.Critical;
            root.history = [{
                key: ++root._seq,
                app: n.appName || "",
                summary: n.summary || "",
                body: n.body || "",
                icon: n.appIcon || "",
                image: n.image || "",
                time: new Date(),
                critical: critical
            }].concat(root.history).slice(0, 50);
            root.unread++;
            if (root.dnd && !critical) { n.expire(); return; }      // no molestar: solo al historial
            n.tracked = true;
            root.popups = [n].concat(root.popups).slice(0, 5);
            n.closed.connect(() => root.popups = root.popups.filter(x => x !== n));
        }
    }

    FileView {
        id: dndFile
        path: Quickshell.statePath("dnd")
        printErrors: false
        onLoaded: root.dnd = dndFile.text().trim() === "1"
    }

    // "hace 5 min" (tick: para que se recalcule mientras lo miras)
    property int tick: 0
    Timer { interval: 30000; repeat: true; running: Ui.control; onTriggered: root.tick++ }
    function ago(d) {
        root.tick;
        const s = Math.floor((Date.now() - d.getTime()) / 1000);
        if (s < 60) return "now";
        if (s < 3600) return Math.floor(s / 60) + " min";
        if (s < 86400) return Math.floor(s / 3600) + " h";
        return Qt.formatDateTime(d, "dd MMM");
    }
}
