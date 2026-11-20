#!/usr/bin/env bash
# Cambia el escritorio de Hyprland entre mi-shell y Frameshell.
#   usar-shell.sh mi      → mi-shell   (config: ~/Projects/dotfiles/hypr/hyprland.lua)
#   usar-shell.sh frame   → Frameshell (config original guardada en ~/.config/hypr/frameshell.lua)
# Después: cerrar sesión y volver a entrar en Hyprland.
set -euo pipefail
HYPR="$HOME/.config/hypr"
MINE="$HOME/Projects/dotfiles/hypr/hyprland.lua"
FRAME="$HYPR/frameshell.lua"

# la primera vez: guardar la config de Frameshell
if [[ -f $HYPR/hyprland.lua && ! -L $HYPR/hyprland.lua && ! -e $FRAME ]]; then
    mv "$HYPR/hyprland.lua" "$FRAME"
    echo "Config de Frameshell guardada en $FRAME"
fi

case "${1:-}" in
    mi)    target="$MINE" ;;
    frame) target="$FRAME" ;;
    *)     echo "uso: $0 mi|frame"; exit 1 ;;
esac

if ! Hyprland --verify-config -c "$target" 2>/dev/null | grep -q "config ok"; then
    echo "La config $target tiene errores, no cambio nada:"
    Hyprland --verify-config -c "$target" 2>&1 | sed -n '/Config parsing result/,$p'
    exit 1
fi

ln -sfn "$target" "$HYPR/hyprland.lua"
echo "Hyprland usará: $target"
echo "Cierra sesión y vuelve a entrar para aplicarlo del todo."
