// Events — eventos locales del calendario, con aviso 15 min antes y a la hora.
// Se guardan en ~/.local/share/mi-shell/events.json (un archivo legible, sin cuentas ni nube).
// Los avisos salen aunque el calendario esté cerrado (notificación de mi-shell, vía notify-send).
// Eventos de todo el día: avisan a las 09:00.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    readonly property int warnBefore: 15          // minutos
    readonly property string allDayAt: "09:00"

    // [{ id, date: "yyyy-MM-dd", time: "HH:mm" | "", title, warned: ["before", "now"] }]
    property var list: []

    function key(d) { return Qt.formatDate(d, "yyyy-MM-dd"); }
    function on(d) {
        const k = key(d);
        return list.filter(e => e.date === k).sort((a, b) => (a.time || "").localeCompare(b.time || ""));
    }
    // días con algo: { "2026-11-21": 2, … } (para el punto de la cuadrícula)
    readonly property var count: {
        const c = {};
        for (const e of list) c[e.date] = (c[e.date] || 0) + 1;
        return c;
    }

    function add(d, time, title) {
        title = title.trim();
        if (title === "") return false;
        time = time.trim();
        if (time !== "") {
            const m = time.match(/^(\d{1,2})[:.h]?(\d{2})?$/);          // 9 · 9:30 · 0930 · 21.15
            if (!m || +m[1] > 23 || +(m[2] || 0) > 59) return false;
            time = m[1].padStart(2, "0") + ":" + (m[2] || "00");
        }
        const e = { id: Date.now().toString(36), date: key(d), time: time, title: title, warned: [] };
        // si ya ha pasado la hora de algún aviso, no lo mandes ahora
        const at = start(e), now = Date.now();
        if (at - warnBefore * 60000 <= now) e.warned.push("before");
        if (at <= now) e.warned.push("now");
        list = list.concat([e]);
        save();
        return true;
    }
    function remove(id) { list = list.filter(e => e.id !== id); save(); }

    function start(e) {
        const [y, mo, d] = e.date.split("-").map(Number);
        const [h, mi] = (e.time || allDayAt).split(":").map(Number);
        return new Date(y, mo - 1, d, h, mi).getTime();
    }

    // ── avisos ──
    function check() {
        const now = Date.now();
        let changed = false;
        for (const e of list) {
            const at = start(e);
            if (!e.warned.includes("before") && now >= at - warnBefore * 60000 && now < at) {
                notify(e, "IN " + warnBefore + " MIN"); e.warned.push("before"); changed = true;
            }
            if (!e.warned.includes("now") && now >= at && now < at + 60 * 60000) {   // tarde, pero menos de 1 h
                notify(e, e.time ? "NOW" : "TODAY"); e.warned.push("now"); changed = true;
            }
        }
        if (changed) { list = list.slice(); save(); }
    }
    function notify(e, when) {
        Quickshell.execDetached(["notify-send", "-a", "Calendar", "-u", "critical", "-i", "x-office-calendar",
                                 when + (e.time ? " · " + e.time : ""), e.title]);
    }
    Timer { interval: 20000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.check() }

    // ── archivo ──
    function save() { file.setText(JSON.stringify(list, null, 1)); }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/share/mi-shell/events.json"
        atomicWrites: true
        printErrors: false
        onLoaded: { try { root.list = JSON.parse(text()); } catch (e) { root.list = []; } root.check(); }
    }
    Process { running: true; command: ["mkdir", "-p", Quickshell.env("HOME") + "/.local/share/mi-shell"] }
}
