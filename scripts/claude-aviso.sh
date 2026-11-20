#!/usr/bin/env bash
# Aviso de agentes de Claude Code (hooks Notification y Stop en ~/.claude/settings.json).
#   claude-aviso.sh Notification   -> el agente te necesita (permiso, pregunta, espera)
#   claude-aviso.sh Stop           -> el agente ha terminado su turno
# Lee el JSON del hook por stdin. Busca en qué ventana / escritorio de Hyprland está el
# agente, manda una notificación y marca ese escritorio en la barra de mi-shell.
# Si estás mirando esa misma ventana, no avisa.
event="${1:-Stop}"
input="$(cat)"
msg="$(jq -r '.message // empty' <<<"$input" 2>/dev/null)"
cwd="$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null)"
proj="$(basename "${cwd:-$PWD}")"

# la ventana del agente: subir por los procesos padre hasta uno que sea una ventana de Hyprland
clients="$(hyprctl clients -j 2>/dev/null)" || exit 0
pid=$$ ws="" addr=""
while [[ -n $pid && $pid -gt 1 ]]; do
    hit="$(jq -r --argjson p "$pid" 'first(.[] | select(.pid == $p) | "\(.workspace.name) \(.address)") // empty' <<<"$clients")"
    if [[ -n $hit ]]; then read -r ws addr <<<"$hit"; break; fi
    pid="$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')"
done

# ¿ya estás en esa ventana? entonces no hace falta avisar
active="$(hyprctl activewindow -j 2>/dev/null | jq -r '.address // empty')"
[[ -n $addr && $addr == "$active" ]] && exit 0

case "$ws" in
    special:code) where="code · $proj" ;;
    "")           where="$proj" ;;
    *)            where="ws $(printf '%02d' "$ws" 2>/dev/null || echo "$ws") · $proj" ;;
esac
if [[ $event == Notification ]]; then
    notify-send -a "Claude Code" -u critical "AGENT NEEDS YOU · $where" "${msg:-Waiting for your input}"
    kind=waiting
else
    notify-send -a "Claude Code" "AGENT DONE · $where" "Finished its turn"
    kind=done
fi
[[ -n $ws ]] && qs -c mi-shell ipc call agents mark "$ws" "$kind" "$addr" >/dev/null 2>&1
exit 0
