// Chat — consultas rápidas a Claude (CLI `claude -p`, con búsqueda web) o a un modelo local (Ollama).
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property string provider: "claude"          // "claude" | "local"
    property bool busy: false
    property string sessionId: ""               // conversación de Claude (para --resume)
    // [{ role: "user"|"assistant"|"error", text: "…" }]
    property var messages: []

    function add(role, text) { messages = messages.concat([{ role: role, text: text }]); }

    function reset() {
        if (busy) proc.running = false;
        messages = []; sessionId = ""; busy = false;
    }
    function setProvider(p) { if (p !== provider) { reset(); provider = p; } }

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
        } else {
            const history = messages.filter(m => m.role !== "error")
                                    .map(m => ({ role: m.role, content: m.text }));
            const body = JSON.stringify({ model: Config.localModel, messages: history, stream: false });
            proc.command = ["curl", "-sS", "-m", "300", Config.localUrl, "-d", body];
        }
        proc.running = true;
    }

    Process {
        id: proc
        workingDirectory: Config.home
        stdout: StdioCollector { id: out }
        stderr: StdioCollector { id: err }
        onExited: code => {
            root.busy = false;
            const raw = out.text.trim();
            try {
                const j = JSON.parse(raw);
                if (root.provider === "claude") {
                    if (j.session_id) root.sessionId = j.session_id;
                    root.add(j.is_error ? "error" : "assistant", j.result || "(no answer)");
                } else {
                    root.add("assistant", (j.message && j.message.content) || j.error || "(no answer)");
                }
            } catch (e) {
                const hint = root.provider === "local"
                    ? "Is Ollama running?  sudo pacman -S ollama-cuda && systemctl enable --now ollama && ollama pull " + Config.localModel
                    : "Does `claude` work in a terminal?";
                root.add("error", (err.text.trim() || raw || ("exit code " + code)) + "\n\n" + hint);
            }
        }
    }
}
