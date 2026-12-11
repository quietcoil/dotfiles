// Chat — consultas rápidas a Claude (CLI `claude -p`, con búsqueda web) o a un modelo local (Ollama).
// Local: la respuesta llega en directo (stream de Ollama, una línea JSON por trozo) y el modelo
// se descarga de la VRAM tras Config.localKeepAlive sin usarlo, o al momento si abres un juego.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs

Singleton {
    id: root

    property string provider: "claude"          // "claude" | "local"
    property bool busy: false
    property string sessionId: ""               // conversación de Claude (para --resume)
    property string live: ""                    // respuesta local que se está escribiendo
    property bool loaded: false                 // el modelo local está en la VRAM
    // [{ role: "user"|"assistant"|"error", text: "…" }]
    property var messages: []

    function add(role, text) { messages = messages.concat([{ role: role, text: text }]); }

    property bool cancelled: false
    function reset() {
        if (busy) { cancelled = true; proc.running = false; local.running = false; }
        messages = []; sessionId = ""; live = ""; busy = false;
    }
    function setProvider(p) { if (p !== provider) { reset(); provider = p; } }
    // parar la respuesta en curso sin borrar la conversación (lo ya escrito por el local se queda)
    function stop() {
        if (!busy) return;
        cancelled = true;
        if (provider === "local" && live !== "") add("assistant", live + "\n\n_(stopped)_");
        else add("error", "Stopped.");
        live = "";
        proc.running = false; local.running = false;
        busy = false;
    }
    // últimas preguntas, para recuperarlas con ↑
    readonly property var asked: messages.filter(m => m.role === "user").map(m => m.text)

    function send(text) {
        text = text.trim();
        if (text === "" || busy) return;
        add("user", text);
        busy = true;
        if (provider === "claude") {
            // solo buscar y leer webs: nada de comandos ni archivos. El texto va primero
            // (--tools / --allowedTools aceptan varios valores y se "comerían" lo que vaya detrás)
            const cmd = ["claude", "-p", text, "--output-format", "json",
                         "--tools", "WebSearch,WebFetch", "--allowedTools", "WebSearch,WebFetch",
                         "--append-system-prompt", Config.claudeSystemPrompt];
            if (sessionId !== "") cmd.push("--resume", sessionId);
            proc.command = cmd;
            proc.running = true;
        } else {
            const history = messages.filter(m => m.role !== "error")
                                    .map(m => ({ role: m.role, content: m.text }));
            const body = JSON.stringify({ model: Config.localModel, messages: history, stream: true,
                                          keep_alive: Config.localKeepAlive });
            live = ""; localErr = "";
            local.command = ["curl", "-sS", "-N", "-m", "300", Config.localUrl, "-d", body];
            local.running = true;
        }
    }

    // sacar el modelo de la VRAM ya (keep_alive 0)
    function unload() {
        if (!loaded) return;
        free.command = ["curl", "-sS", "-m", "10", Config.localUrl, "-d",
                        JSON.stringify({ model: Config.localModel, messages: [], keep_alive: 0 })];
        free.running = true;
        loaded = false;
    }
    Process { id: free }

    // tras keep_alive sin usarlo, Ollama lo descarga solo; aquí solo lo apuntamos
    Timer { id: idle; interval: 5 * 60 * 1000; onTriggered: root.loaded = false }

    // al abrir un juego de Steam: VRAM libre para él
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "openwindow" && ev.data.split(",")[2]?.startsWith("steam_app_")) root.unload();
        }
    }

    // ── Claude ──
    Process {
        id: proc
        workingDirectory: Config.home
        stdout: StdioCollector { id: out }
        stderr: StdioCollector { id: err }
        onExited: code => {
            root.busy = false;
            if (root.cancelled) { root.cancelled = false; return; }
            const raw = out.text.trim();
            try {
                const j = JSON.parse(raw);
                if (j.session_id) root.sessionId = j.session_id;
                root.add(j.is_error ? "error" : "assistant", j.result || "(no answer)");
            } catch (e) {
                root.add("error", (err.text.trim() || raw || ("exit code " + code)) + "\n\nDoes `claude` work in a terminal?");
            }
        }
    }

    // ── local (Ollama, en directo) ──
    property string localErr: ""
    Process {
        id: local
        workingDirectory: Config.home
        stdout: SplitParser {
            onRead: line => {
                try {
                    const j = JSON.parse(line);
                    if (j.error) root.localErr = j.error;
                    else if (j.message) root.live += j.message.content;
                } catch (e) { root.localErr += line; }
            }
        }
        stderr: StdioCollector { id: lerr }
        onExited: code => {
            root.busy = false;
            if (root.cancelled) { root.cancelled = false; root.live = ""; return; }
            if (root.live !== "") {
                root.add("assistant", root.live);
                root.loaded = true; idle.restart();
            } else {
                root.add("error", (root.localErr || lerr.text.trim() || ("exit code " + code)) +
                    "\n\nIs Ollama running?  sudo pacman -S ollama-cuda && sudo systemctl enable --now ollama && ollama pull " + Config.localModel);
            }
            root.live = "";
        }
    }
}
