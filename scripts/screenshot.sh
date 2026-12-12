#!/bin/sh
# Screenshots on Hyprland (grim + slurp):
#   screenshot.sh          full screen                                          (Print)
#   screenshot.sh region   select an area with the mouse                         (Super+Shift+S)
#   screenshot.sh edit     select, then draw / blur / crop it with satty         (Super+Shift+E)
#   screenshot.sh text     select, then copy the TEXT in it (OCR, tesseract)     (Super+Shift+T)
#   screenshot.sh color    color picker: copies the pixel's color (hyprpicker)   (Super+Shift+P)
# Images are saved to ~/Pictures/Screenshots and copied to the clipboard; Esc cancels.
dir="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Screenshots"
mkdir -p "$dir"
f="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

missing() { notify-send -a Screenshot -i dialog-warning "$1 isn't installed" "Install it with: ./install.sh --only $2"; exit 1; }

# notification with buttons: click = open · EDIT (if satty is there) · FOLDER. In the background: doesn't block
notify() {
  (
    if command -v satty >/dev/null; then
      a=$(notify-send -a Screenshot -i "$1" -w -A default=Open -A edit=EDIT -A folder=FOLDER "Screenshot saved" "Copied to the clipboard · ${1#"$HOME"/}")
    else
      a=$(notify-send -a Screenshot -i "$1" -w -A default=Open -A folder=FOLDER "Screenshot saved" "Copied to the clipboard · ${1#"$HOME"/}")
    fi
    case "$a" in
      default) xdg-open "$1" ;;
      edit)    satty --filename "$1" --output-filename "$1" --copy-command wl-copy --early-exit ;;
      folder)  xdg-open "$dir" ;;
    esac
  ) >/dev/null 2>&1 &
}

[ "$1" = color ] || { command -v grim >/dev/null && command -v slurp >/dev/null; } || missing "grim / slurp" screenshots

case "$1" in
  region)
    g="$(slurp)" || exit 0
    grim -g "$g" "$f" || exit 1
    wl-copy --type image/png < "$f"; notify "$f" ;;
  edit)
    command -v satty >/dev/null || missing satty annotate
    g="$(slurp)" || exit 0
    grim -g "$g" - | satty --filename - --output-filename "$f" --copy-command wl-copy --early-exit --initial-tool arrow ;;
  text)
    command -v tesseract >/dev/null || missing tesseract ocr
    # every installed language among English and Spanish (English always)
    langs=$(tesseract --list-langs 2>/dev/null | tail -n +2 | grep -xE 'spa|eng' | paste -sd+)
    g="$(slurp)" || exit 0
    t=$(grim -g "$g" -t png -s 2 - | tesseract - - -l "${langs:-eng}" 2>/dev/null | sed -e 's/[[:space:]]*$//' | sed -e '/./,$!d')
    if [ -z "$t" ]; then
      notify-send -a Screenshot -i dialog-warning "No text found" "Try a bigger or sharper area"
    else
      printf '%s' "$t" | wl-copy
      notify-send -a Screenshot -i edit-copy "Text copied" "$(printf '%s' "$t" | head -c 200)"
    fi ;;
  color)
    command -v hyprpicker >/dev/null || missing hyprpicker picker
    c=$(hyprpicker -a -f hex 2>/dev/null) || exit 0
    [ -n "$c" ] || exit 0
    # a swatch of the color as the notification's icon
    s="${XDG_RUNTIME_DIR:-/tmp}/color-$(printf '%s' "$c" | tr -d '#').png"
    python3 - "$c" "$s" <<'PY' 2>/dev/null || s=color-picker
import sys, zlib, struct
c = bytes.fromhex(sys.argv[1].lstrip("#")[:6]); n = 64
raw = b"".join(b"\0" + c * n for _ in range(n))
chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
open(sys.argv[2], "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", n, n, 8, 2, 0, 0, 0))
                              + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))
PY
    notify-send -a Screenshot -i "$s" "$c copied" "$(printf '%s' "$c" | sed 's/#//' | awk '{printf "rgb(%d, %d, %d)", strtonum("0x" substr($0,1,2)), strtonum("0x" substr($0,3,2)), strtonum("0x" substr($0,5,2))}')" ;;
  *)
    grim "$f" || exit 1
    wl-copy --type image/png < "$f"; notify "$f" ;;
esac
