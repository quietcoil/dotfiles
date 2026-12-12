#!/bin/sh
# Prepara un fondo para mi-shell (lo llama Settings.qml al elegirlo en Super+I):
#   <nombre>-ascii.png                         versión ASCII (Super+W), al lado del fondo
#   ~/.cache/mi-shell/wallpaper/<nombre>-lines.png   orden de "impresión" de la imagen normal
#   ~/.cache/mi-shell/wallpaper/<nombre>-ascii.png   orden de "impresión" de la ASCII
# Solo crea lo que falta. Uso: preparar.sh /ruta/al/fondo.jpg
set -e
src="$1"
[ -f "$src" ] || { echo "no existe: $src" >&2; exit 1; }
# sin python-numpy / python-pillow no se puede: el fondo se ve igual, solo sin versión ASCII
python3 -c 'import numpy, PIL' 2>/dev/null || exit 0
tools="$(dirname "$(readlink -f "$0")")"
stem="$(basename "${src%.*}")"
alt="${src%.*}-ascii.png"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/mi-shell/wallpaper"
mkdir -p "$cache"
hecho=""

[ -s "$alt" ] || { python3 "$tools/ascii_wallpaper.py" "$src" "$alt" >/dev/null; hecho=1; }
[ -s "$cache/$stem-lines.png" ] || python3 "$tools/print_order.py" "$src" "$cache/$stem-lines.png" --cell 3 >/dev/null
# misma rejilla que imprime ascii_wallpaper.py con su tamaño de letra por defecto
[ -s "$cache/$stem-ascii.png" ] || python3 "$tools/print_order.py" "$alt" "$cache/$stem-ascii.png" --cell 8x16 --offset 0,4 >/dev/null

[ -n "$hecho" ] && notify-send -a Wallpaper -i "$alt" "ASCII version ready" "Super+W switches to it"
exit 0
