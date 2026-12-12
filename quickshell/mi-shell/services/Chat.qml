// Chat — quick questions to Claude (the `claude -p` CLI, with web search) or to a local model (Ollama).
// Local: the answer streams in live (Ollama stream, one JSON line per chunk) and the model leaves
// VRAM after Config.localKeepAlive unused, or right away when you open a game.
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
    property string sessionId: ""               // Claude conversation (for --resume)
    property string live: ""                    // local answer being written
    property bool loaded: false                 // the local model is in VRAM
    // [{ role: "user"|"assistant"|"error", text: "…" }]
    property var messages: []

    function add(role, text) { messages = messages.concat([{ role: role, text: text }]); }

    property bool cancelled: false
    function reset() {
        if (busy) { cancelled = true; proc.running = false; local.running = false; }
        messages = []; sessionId = ""; live = ""; busy = false;
    }
    function setProvider(p) { if (p !== provider) { reset(); provider = p; } }
    // stop the current answer without clearing the conversation (what the local model wrote stays)
    function stop() {
        if (!busy) return;
        cancelled = true;
        if (provider === "local" && live !== "") add("assistant", live + "\n\n_(stopped)_");
        else add("error", "Stopped.");
        live = "";
        proc.running = false; local.running = false;
        busy = false;
    }
    // previous questions, to bring them back with ↑
    readonly property var asked: messages.filter(m => m.role === "user").map(m => m.text)

    function send(text) {
        text = text.trim();
        if (text === "" || busy) return;
        add("user", text);
        busy = true;
        if (provider === "claude") {
            // only search and read the web: no commands or files. The text goes first
            // (--tools / --allowedTools take several values and would "eat" what follows them).
            // Through sh: if claude isn't installed, Quickshell would never report the process ending
            const cmd = ["sh", "-c", 'command -v claude >/dev/null || exit 127; exec claude "$@"', "sh",
                         "-p", text, "--output-format", "json",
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

    // take the model out of VRAM now (keep_alive 0)
    function unload() {
        if (!loaded) return;
        free.command = ["curl", "-sS", "-m", "10", Config.localUrl, "-d",
                        JSON.stringify({ model: Config.localModel, messages: [], keep_alive: 0 })];
        free.running = true;
        loaded = false;
    }
    Process { id: free }

    // after keep_alive unused, Ollama unloads it by itself; here we only note that
    Timer { id: idle; interval: 5 * 60 * 1000; onTriggered: root.loaded = false }

    // when a Steam game opens: free VRAM for it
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
            if (code === 127) {
                root.add("error", "Claude Code isn't installed. Install it with the installer:  ./install.sh --only claude\nthen run  claude  once in a terminal to log in.");
                return;
            }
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

    // ── local (Ollama, streaming) ──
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
                    "\n\nIs Ollama running? Install it with  ./install.sh --only ollama  then run  ollama pull " + Config.localModel);
            }
            root.live = "";
        }
    }
}
