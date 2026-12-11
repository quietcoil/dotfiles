#!/bin/sh
# Captura de pantalla en Hyprland: "captura zona" (seleccionar con el ratón) o "captura" (pantalla entera).
# Guarda en ~/Pictures/Capturas, la copia al portapapeles y avisa con una notificación.
dir="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Capturas"
mkdir -p "$dir"
f="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
if [ "$1" = "zona" ]; then
  g="$(slurp)" || exit 0   # Esc cancela
  grim -g "$g" "$f" || exit 1
else
  grim "$f" || exit 1
fi
wl-copy --type image/png < "$f"
notify-send -i "$f" "Captura guardada" "Copiada al portapapeles · $f"
