#!/usr/bin/env bash
# Avisos de agentes de Claude Code (hooks: claude/hooks.json, los instala ./install.sh --with hooks).
#   claude-aviso.sh UserPromptSubmit  -> apunta cuándo empezó el turno (para decir cuánto tardó)
#   claude-aviso.sh Notification      -> el agente te necesita (permiso, pregunta) o lleva rato esperando
#   claude-aviso.sh Stop              -> el agente ha terminado su turno
#
# Lee el JSON del hook por stdin. Busca en qué ventana / escritorio de Hyprland está el agente y:
#  · manda UNA notificación por agente, que se va actualizando (no se apilan); con botón "GO"
#    (y clic en la tarjeta) para saltar a su ventana
#  · título = el nombre de la sesión (el que pone Claude Code), o la carpeta del proyecto
#  · al terminar: las primeras líneas de la respuesta y cuánto ha tardado
#  · sonido corto si te necesita, o si terminó algo largo (≥ 30 s); nunca con "no molestar"
#  · marca el escritorio en la barra de mi-shell (rojo = te espera, verde = terminó)
# No avisa si ya estás mirando esa ventana, ni para Claude sin ventana (p. ej. el chat de la barra).
event="${1:-Stop}"
input="$(cat)"
j() { jq -r "$1 // empty" <<<"$input" 2>/dev/null; }
session="$(j .session_id)"; session="${session:-none}"
state="${XDG_RUNTIME_DIR:-/tmp}/claude-aviso"; mkdir -p "$state"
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

# la ventana del agente: subir por los procesos padre hasta uno que sea una ventana de Hyprland
clients="$(hyprctl clients -j 2>/dev/null)" || exit 0
pid=$$ ws="" addr=""
while [[ -n $pid && $pid -gt 1 ]]; do
    hit="$(jq -r --argjson p "$pid" 'first(.[] | select(.pid == $p) | "\(.workspace.name) \(.address)") // empty' <<<"$clients")"
    if [[ -n $hit ]]; then read -r ws addr <<<"$hit"; break; fi
    pid="$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')"
done
[[ -z $addr ]] && exit 0                      # sin ventana (claude -p del chat de la barra…): nada

# ¿ya estás en esa ventana? entonces no hace falta avisar
active="$(hyprctl activewindow -j 2>/dev/null | jq -r '.address // empty')"
[[ $addr == "$active" && -z $CLAUDE_AVISO_FORCE ]] && exit 0   # CLAUDE_AVISO_FORCE=1: probar aunque la mires

# nombre de la sesión (Claude Code lo guarda en el transcript como "ai-title")
title=""
[[ -f $transcript ]] && title="$(grep '"type":"ai-title"' "$transcript" | tail -n1 | jq -r '.aiTitle // empty' 2>/dev/null)"
title="${title:-$proj}"
case "$ws" in
    5) where="dev" ;;
    special:*) where="${ws#special:}" ;;
    *) where="ws $(printf '%02d' "$ws" 2>/dev/null || echo "$ws")" ;;
esac

# "no molestar" de mi-shell → sin sonido (los avisos normales ya no salen; los urgentes sí)
dnd=0
for f in "$HOME"/.local/state/quickshell/by-shell/*/dnd; do [[ -f $f && $(cat "$f") == 1 ]] && dnd=1; done
sound() { [[ $dnd == 0 ]] && command -v pw-play >/dev/null && (pw-play --volume 0.6 "/usr/share/sounds/freedesktop/stereo/$1.oga" >/dev/null 2>&1 &); }

# texto plano y corto a partir de markdown
plain() { sed -E 's/```[a-z]*//g; s/[*_`#>]+//g; s/\[([^]]*)\]\([^)]*\)/\1/g' | tr '\n' ' ' | tr -s ' ' | cut -c1-"$1"; }

if [[ $event == Notification ]]; then
    if [[ $msg == *"waiting for your input"* ]]; then
        # recordatorio de inactividad: sobra si ya te avisamos de que terminó hace poco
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
    # turno corto (< 20 s): acabas de irte de la ventana; basta con marcar el escritorio en la barra
    if [[ -f $state/$session.start ]] && (( s < 20 )) && [[ -z $CLAUDE_AVISO_FORCE ]]; then
        qs -c mi-shell ipc call agents mark "$ws" "done" "$addr" >/dev/null 2>&1
        exit 0
    fi
    (( s >= 30 )) && sound complete
    # la respuesta: el último texto del agente POSTERIOR al inicio del turno. Claude Code puede lanzar
    # este hook antes de terminar de escribir el transcript → reintentar hasta 3 s (si no, saldría la
    # respuesta anterior)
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

# una tarjeta por agente: reemplaza la anterior (-r) y espera al botón en segundo plano
idf="$state/$session.nid"
rid=(); [[ -f $idf ]] && rid=(-r "$(cat "$idf")")
(
    # x-mi-shell-*: pistas propias para que mi-shell dibuje la tarjeta de agente (estado + línea de datos)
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
