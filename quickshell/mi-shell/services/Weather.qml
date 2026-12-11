// Weather — el tiempo de wttr.in (sin cuenta ni clave). Lugar: Config.weatherLocation, o vacío =
// por tu IP (con la VPN puesta saldrá el de la VPN). Se pide al arrancar y cada 30 min.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root
    property bool ok: false
    property string place: ""
    property int temp: 0
    property int feels: 0
    property string desc: ""
    property string icon: ""
    property var days: []        // [{ date: Date, max, min, icon, desc }]

    // códigos de wttr.in (WWO) → icono Nerd Font
    function glyph(code, night) {
        code = parseInt(code);
        if (code === 113) return night ? "󰖔" : "󰖙";                    // despejado (luna de noche)
        if (code === 116) return night ? "󰼱" : "󰖕";                    // algo nuboso
        if (code === 119 || code === 122) return "󰖐";                   // nublado
        if ([143, 248, 260].includes(code)) return "󰖑";                 // niebla
        if ([200, 386, 389, 392, 395].includes(code)) return "󰖓";       // tormenta
        if ([179, 182, 185, 227, 230, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377].includes(code)) return "󰖘"; // nieve
        return "󰖗";                                                     // lluvia
    }

    function refresh() { proc.running = true; }
    function forDay(d) {
        return days.find(x => x.date.getFullYear() === d.getFullYear() && x.date.getMonth() === d.getMonth()
                              && x.date.getDate() === d.getDate()) ?? null;
    }
    Process {
        id: proc
        command: ["curl", "-sf", "-m", "10", "https://wttr.in/" + encodeURIComponent(Config.weatherLocation) + "?format=j1"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    const c = j.current_condition[0];
                    root.temp = parseInt(c.temp_C);
                    root.feels = parseInt(c.FeelsLikeC);
                    root.desc = c.weatherDesc[0].value;
                    // ¿de noche? con la salida y puesta del sol de hoy ("07:45 AM")
                    const astro = j.weather[0].astronomy[0];
                    const mins = t => { const m = t.match(/(\d+):(\d+) (AM|PM)/); return m ? (+m[1] % 12 + (m[3] === "PM" ? 12 : 0)) * 60 + +m[2] : -1; };
                    const now = new Date(), cur = now.getHours() * 60 + now.getMinutes();
                    const rise = mins(astro.sunrise), set = mins(astro.sunset);
                    root.icon = root.glyph(c.weatherCode, rise >= 0 && set >= 0 && (cur < rise || cur >= set));
                    root.place = j.nearest_area?.[0]?.areaName?.[0]?.value || "";
                    root.days = j.weather.map(d => {
                        const [y, m, dd] = d.date.split("-").map(Number);
                        const noon = d.hourly[4] || d.hourly[0];
                        return { date: new Date(y, m - 1, dd), max: parseInt(d.maxtempC), min: parseInt(d.mintempC),
                                 icon: root.glyph(noon.weatherCode), desc: noon.weatherDesc[0].value };
                    });
                    root.ok = true;
                } catch (e) { /* sin red o respuesta rara: se queda lo último */ }
            }
        }
    }
    Timer { interval: 30 * 60 * 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.refresh() }
}
