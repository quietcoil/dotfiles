#!/bin/sh
# Brillo de la pantalla (teclas de brillo de los portátiles, desde hypr/hyprland.lua):
#   brillo.sh 5%+   ·   brillo.sh 5%-
# Cambia el brillo con brightnessctl (nunca por debajo del 1 %, para no dejar la pantalla negra)
# y lo enseña en el aviso en pantalla de mi-shell.
command -v brightnessctl >/dev/null || exit 0
p=$(brightnessctl -m -n1 set "${1:-5%+}" | cut -d, -f4 | tr -d %)
[ -n "$p" ] && qs -c mi-shell ipc call osd brightness "$p" >/dev/null 2>&1
exit 0
