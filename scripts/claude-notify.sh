#!/usr/bin/env bash
# Claude Code agent notifications (hooks: claude/hooks.json, installed by ./install.sh --with hooks).
#   claude-notify.sh UserPromptSubmit  -> notes when the turn started (to say how long it took)
#   claude-notify.sh Notification      -> the agent needs you (permission, a question) or has been waiting a while
#   claude-notify.sh Stop              -> the agent finished its turn
#
# Reads the hook's JSON on stdin. Finds the Hyprland window / workspace the agent is in, and:
#  · sends ONE notification per agent, updated in place (they don't stack); with a "GO" button
#    (and a click on the card) to jump to its window
#  · title = the session name (the one Claude Code sets), or the project folder
#  · when done: the first lines of the answer and how long it took
#  · a short sound if it needs you, or if something long (≥ 30 s) finished; never with "do not disturb"
#  · marks the workspace in mi-shell's bar (red = waiting for you, green = done)
# No notification if you're already looking at that window, or for Claude without a window (e.g. the bar's chat).
event="${1:-Stop}"
input="$(cat)"
j() { jq -r "$1 // empty" <<<"$input" 2>/dev/null; }
session="$(j .session_id)"; session="${session:-none}"
state="${XDG_RUNTIME_DIR:-/tmp}/claude-notify"; mkdir -p "$state"
now=$(date +%s)

if [[ $event == UserPromptSubmit ]]; then
    echo "$now" > "$state/$session.start"
    rm -f "$state/$session.stopped"
    exit 0
fi

msg="$(j .message)"
cwd="$(j .cwd)"
transcript="$(j .transcript_path)"
proj="$(basename "${cwd:-$PWD}")"

# the agent's window: walk up the parent processes until one is a Hyprland window
clients="$(hyprctl clients -j 2>/dev/null)" || exit 0
pid=$$ ws="" addr=""
while [[ -n $pid && $pid -gt 1 ]]; do
    hit="$(jq -r --argjson p "$pid" 'first(.[] | select(.pid == $p) | "\(.workspace.name) \(.address)") // empty' <<<"$clients")"
    if [[ -n $hit ]]; then read -r ws addr <<<"$hit"; break; fi
    pid="$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')"
done
[[ -z $addr ]] && exit 0                      # no window (claude -p from the bar's chat…): nothing

# already in that window? then there's no need to notify
active="$(hyprctl activewindow -j 2>/dev/null | jq -r '.address // empty')"
[[ $addr == "$active" && -z $CLAUDE_NOTIFY_FORCE ]] && exit 0   # CLAUDE_NOTIFY_FORCE=1: test it while looking at it

# session name (Claude Code stores it in the transcript as "ai-title")
title=""
[[ -f $transcript ]] && title="$(grep '"type":"ai-title"' "$transcript" | tail -n1 | jq -r '.aiTitle // empty' 2>/dev/null)"
title="${title:-$proj}"
case "$ws" in
    5) where="dev" ;;
    special:*) where="${ws#special:}" ;;
    *) where="ws $(printf '%02d' "$ws" 2>/dev/null || echo "$ws")" ;;
esac

# mi-shell's "do not disturb" → no sound (normal notifications don't show anyway; urgent ones do)
dnd=0
for f in "$HOME"/.local/state/quickshell/by-shell/*/dnd; do [[ -f $f && $(cat "$f") == 1 ]] && dnd=1; done
sound() { [[ $dnd == 0 ]] && command -v pw-play >/dev/null && (pw-play --volume 0.6 "/usr/share/sounds/freedesktop/stereo/$1.oga" >/dev/null 2>&1 &); }

# short plain text from markdown
plain() { sed -E 's/```[a-z]*//g; s/[*_`#>]+//g; s/\[([^]]*)\]\([^)]*\)/\1/g' | tr '\n' ' ' | tr -s ' ' | cut -c1-"$1"; }

if [[ $event == Notification ]]; then
    if [[ $msg == *"waiting for your input"* ]]; then
        # idle reminder: not needed if we told you it finished a little while ago
        [[ -f $state/$session.stopped ]] && (( now - $(cat "$state/$session.stopped") < 600 )) && exit 0
        kind=waiting; urgency=normal
        summary="WAITING · $title"
        body="${msg}"
    else
        kind=waiting; urgency=critical
        summary="NEEDS YOU · $title"
        body="${msg:-Waiting for your input}"
        sound message-new-instant
    fi
else
    kind='done'; urgency=normal
    took="" s=0 start=0
    if [[ -f $state/$session.start ]]; then
        start=$(cat "$state/$session.start")
        s=$(( now - start ))
        (( s >= 60 )) && took="$((s / 60))m $((s % 60))s" || took="${s}s"
    fi
    echo "$now" > "$state/$session.stopped"
    # short turn (< 20 s): you just left the window; marking the workspace in the bar is enough
    if [[ -f $state/$session.start ]] && (( s < 20 )) && [[ -z $CLAUDE_NOTIFY_FORCE ]]; then
        qs -c mi-shell ipc call agents mark "$ws" "done" "$addr" >/dev/null 2>&1
        exit 0
    fi
    (( s >= 30 )) && sound complete
    # the answer: the agent's last text AFTER the turn started. Claude Code may run this hook before
    # it finishes writing the transcript → retry for up to 3 s (otherwise the previous answer
    # would show up)
    last=""
    if [[ -f $transcript ]]; then
        for _ in 1 2 3 4 5 6 7 8 9 10 11 12; do
            last="$(tac "$transcript" | jq -r --argjson st "$start" '
                select(.type == "assistant" and ((.timestamp // "") | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601? // 0) >= $st)
                | .message.content[]? | select(.type == "text") | .text' 2>/dev/null | head -n 40 | plain 220)"
            [[ -n $last ]] && break
            sleep 0.25
        done
    fi
    summary="DONE · $title"
    body="${last:-Finished its turn}"
fi
meta="$where · $proj${took:+ · took $took}"

# one card per agent: replaces the previous one (-r) and waits for the button in the background
idf="$state/$session.nid"
rid=(); [[ -f $idf ]] && rid=(-r "$(cat "$idf")")
(
    # x-mi-shell-*: our own hints so mi-shell draws the agent card (state + details line)
    notify-send -a "Claude Code" -i kitty -u "$urgency" "${rid[@]}" -p -w \
        -h "string:x-mi-shell-agent:$kind" -h "string:x-mi-shell-meta:$meta" \
        -A default=Open -A go="GO TO WINDOW →" "$summary" "$body" 2>/dev/null | {
        read -r id && echo "$id" > "$idf"
        read -r action
        [[ $action == default || $action == go ]] && hyprctl dispatch "hl.dsp.focus({ window = \"address:$addr\" })" >/dev/null
    }
) </dev/null >/dev/null 2>&1 &
disown

qs -c mi-shell ipc call agents mark "$ws" "$kind" "$addr" >/dev/null 2>&1
exit 0
