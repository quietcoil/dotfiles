#!/bin/sh
# Prepares a wallpaper for mi-shell (Settings.qml runs it when you pick one in Super+I):
#   <name>-ascii.png                                ASCII version (Super+W), next to the wallpaper
#   ~/.cache/mi-shell/wallpaper/<name>-lines.png    "printing" order of the normal image
#   ~/.cache/mi-shell/wallpaper/<name>-ascii.png    "printing" order of the ASCII one
# Only makes what's missing. Usage: prepare.sh /path/to/wallpaper.jpg
set -e
src="$1"
[ -f "$src" ] || { echo "not found: $src" >&2; exit 1; }
# without python-numpy / python-pillow it can't be done: the wallpaper looks the same, just with no ASCII version
python3 -c 'import numpy, PIL' 2>/dev/null || exit 0
tools="$(dirname "$(readlink -f "$0")")"
stem="$(basename "${src%.*}")"
alt="${src%.*}-ascii.png"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/mi-shell/wallpaper"
mkdir -p "$cache"
made=""

[ -s "$alt" ] || { python3 "$tools/ascii_wallpaper.py" "$src" "$alt" >/dev/null; made=1; }
[ -s "$cache/$stem-lines.png" ] || python3 "$tools/print_order.py" "$src" "$cache/$stem-lines.png" --cell 3 >/dev/null
# the same grid ascii_wallpaper.py prints with its default font size
[ -s "$cache/$stem-ascii.png" ] || python3 "$tools/print_order.py" "$alt" "$cache/$stem-ascii.png" --cell 8x16 --offset 0,4 >/dev/null

[ -n "$made" ] && notify-send -a Wallpaper -i "$alt" "ASCII version ready" "Super+W switches to it"
exit 0
