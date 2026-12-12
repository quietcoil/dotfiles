#!/bin/sh
# Screen brightness (laptop brightness keys, from hypr/hyprland.lua):
#   brightness.sh 5%+   ·   brightness.sh 5%-
# Changes it with brightnessctl (never below 1 %, so the screen never goes black)
# and shows it in mi-shell's on-screen display.
command -v brightnessctl >/dev/null || exit 0
p=$(brightnessctl -m -n1 set "${1:-5%+}" | cut -d, -f4 | tr -d %)
[ -n "$p" ] && qs -c mi-shell ipc call osd brightness "$p" >/dev/null 2>&1
exit 0
