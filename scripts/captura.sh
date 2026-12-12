#!/bin/sh
# Capturas en Hyprland (grim + slurp; Spectacle no funciona en Hyprland):
#   captura          pantalla entera                                     (Impr)
#   captura zona     seleccionar con el ratón                            (Super+Shift+S)
#   captura editar   seleccionar y pintar / tapar / recortar con satty   (Super+Shift+E)
#   captura texto    seleccionar y copiar el TEXTO que hay (OCR, tesseract)  (Super+Shift+T)
#   captura color    cuentagotas: copia el color del píxel (hyprpicker)  (Super+Shift+P)
# Las imágenes se guardan en ~/Pictures/Capturas y se copian al portapapeles; Esc cancela.
dir="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Capturas"
mkdir -p "$dir"
f="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

falta() { notify-send -a Capturas -i dialog-warning "Falta $1" "Instálalo con: sudo pacman -S $2"; exit 1; }

# aviso con botones: clic = abrir · EDITAR (si hay satty) · CARPETA. En segundo plano: no bloquea
avisar() {
  (
    if command -v satty >/dev/null; then
      a=$(notify-send -a Capturas -i "$1" -w -A default=Open -A edit=EDIT -A folder=FOLDER "Captura guardada" "Copiada al portapapeles · ${1#"$HOME"/}")
    else
      a=$(notify-send -a Capturas -i "$1" -w -A default=Open -A folder=FOLDER "Captura guardada" "Copiada al portapapeles · ${1#"$HOME"/}")
    fi
    case "$a" in
      default) xdg-open "$1" ;;
      edit)    satty --filename "$1" --output-filename "$1" --copy-command wl-copy --early-exit ;;
      folder)  xdg-open "$dir" ;;
    esac
  ) >/dev/null 2>&1 &
}

[ "$1" = color ] || { command -v grim >/dev/null && command -v slurp >/dev/null; } || falta "grim / slurp" "grim slurp"

case "$1" in
  zona)
    g="$(slurp)" || exit 0
    grim -g "$g" "$f" || exit 1
    wl-copy --type image/png < "$f"; avisar "$f" ;;
  editar)
    command -v satty >/dev/null || falta satty satty
    g="$(slurp)" || exit 0
    grim -g "$g" - | satty --filename - --output-filename "$f" --copy-command wl-copy --early-exit --initial-tool arrow ;;
  texto)
    command -v tesseract >/dev/null || falta tesseract "tesseract tesseract-data-spa"
    # español si está instalado, siempre inglés
    langs=$(tesseract --list-langs 2>/dev/null | tail -n +2 | grep -xE 'spa|eng' | paste -sd+)
    g="$(slurp)" || exit 0
    t=$(grim -g "$g" -t png -s 2 - | tesseract - - -l "${langs:-eng}" 2>/dev/null | sed -e 's/[[:space:]]*$//' | sed -e '/./,$!d')
    if [ -z "$t" ]; then
      notify-send -a Capturas -i dialog-warning "No text found" "Try a bigger or sharper area"
    else
      printf '%s' "$t" | wl-copy
      notify-send -a Capturas -i edit-copy "Text copied" "$(printf '%s' "$t" | head -c 200)"
    fi ;;
  color)
    command -v hyprpicker >/dev/null || falta hyprpicker hyprpicker
    c=$(hyprpicker -a -f hex 2>/dev/null) || exit 0
    [ -n "$c" ] || exit 0
    # muestra del color como icono del aviso
    s="${XDG_RUNTIME_DIR:-/tmp}/color-$(printf '%s' "$c" | tr -d '#').png"
    python3 - "$c" "$s" <<'PY' 2>/dev/null || s=color-picker
import sys, zlib, struct
c = bytes.fromhex(sys.argv[1].lstrip("#")[:6]); n = 64
raw = b"".join(b"\0" + c * n for _ in range(n))
chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
open(sys.argv[2], "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", n, n, 8, 2, 0, 0, 0))
                              + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))
PY
    notify-send -a Capturas -i "$s" "$c copied" "$(printf '%s' "$c" | sed 's/#//' | awk '{printf "rgb(%d, %d, %d)", strtonum("0x" substr($0,1,2)), strtonum("0x" substr($0,3,2)), strtonum("0x" substr($0,5,2))}')" ;;
  *)
    grim "$f" || exit 1
    wl-copy --type image/png < "$f"; avisar "$f" ;;
esac
