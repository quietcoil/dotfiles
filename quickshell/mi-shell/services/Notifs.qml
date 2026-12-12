// Notifs — mi-shell's notification server, history and "do not disturb".
//  popups:  the ones on screen now (modules/Notifications.qml)
//  history: a copy of the last 100 (control center), even after they expire.
//           Saved to disk (notifications.json); the ones older than Settings.notifDays
//           days are deleted by themselves.
//  dnd:     do not disturb — only urgent ones get through; the rest go straight to the history.
//           Remembered across restarts.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs

Singleton {
    id: root

    property var popups: []          // live Notification objects
    property var history: []         // [{ key, app, summary, body, icon, image, time (ms), critical }]
    property int unread: 0           // arrived since you last opened the control center
    property bool dnd: false

    function setDnd(on) { dnd = on; dndFile.setText(on ? "1" : "0"); }
    function clearHistory() { history = []; unread = 0; save(); }
    function forget(key) { history = history.filter(h => h.key !== key); save(); }

    // ── history on disk, with expiry ──
    readonly property real maxAge: Settings.notifDays * 86400000
    function prune() {
        const keep = history.filter(h => Date.now() - h.time < maxAge);
        if (keep.length !== history.length) { history = keep; save(); }
    }
    function save() { saveTimer.restart(); }
    Timer {          // batches writes (notifications come in bursts)
        id: saveTimer
        interval: 1500
        onTriggered: histFile.setText(JSON.stringify({ unread: root.unread, history: root.history }))
    }
    FileView {
        id: histFile
        path: Quickshell.statePath("notifications.json")
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(histFile.text());
                // the ones that arrived before loading (at startup) go first
                root.history = root.history.concat(d.history || []).slice(0, 100);
                root.unread += d.unread || 0;
                root._seq = Math.max(root._seq, ...root.history.map(h => h.key));
                root.prune();
            } catch (e) {}
        }
    }
    Timer { interval: 3600000; repeat: true; running: true; onTriggered: root.prune() }
    onMaxAgeChanged: prune()
    function seen() { if (unread) { unread = 0; save(); } }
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
                // in-memory images (image://…) don't survive a restart: only paths are saved
                image: /^(file:\/\/|\/)/.test(n.image || "") ? n.image : "",
                time: Date.now(),
                critical: critical
            }].concat(root.history).slice(0, 100);
            root.unread++;
            root.save();
            if ((root.dnd || Extras.game) && !critical) { n.expire(); return; }   // do not disturb / game mode: history only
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

    // "5 min" ago (tick: so it's recomputed while you look at it)
    property int tick: 0
    Timer { interval: 30000; repeat: true; running: Ui.control; onTriggered: root.tick++ }
    function ago(t) {
        root.tick;
        const d = new Date(t);
        const s = Math.floor((Date.now() - d.getTime()) / 1000);
        if (s < 60) return "now";
        if (s < 3600) return Math.floor(s / 60) + " min";
        if (s < 86400) return Math.floor(s / 3600) + " h";
        return Qt.formatDateTime(d, "dd MMM");
    }
}
