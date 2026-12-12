#!/usr/bin/env bash
# "MiShell" GTK theme: GTK/GNOME apps (pavucontrol, file dialogs…) in the EVA Nothing palette
# with square corners. Installs the theme and the GTK settings.
set -euo pipefail
# The theme lives in the repo (gtk/MiShell) and is copied to ~/.local/share/themes/MiShell.
# (Made from Frameshell's "Frame" theme, with the EVA Nothing palette and everything square.)
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
SRC="$(cd "$(dirname "$0")/.." && pwd)/gtk/MiShell"
DST="$DATA/themes/MiShell"
[[ -d $SRC ]] || { echo "Can't find $SRC"; exit 1; }
rm -rf "$DST"; mkdir -p "$(dirname "$DST")"; cp -a "$SRC" "$DST"

# ~/.config/gtk-*: use the theme, plus YAMIS-Nothing and Inter when installed
mkdir -p "$CONFIG/gtk-3.0" "$CONFIG/gtk-4.0"
cat > "$CONFIG/gtk-4.0/gtk.css" <<CSS
/* mi-shell: libadwaita doesn't load themes; this file gives it the palette and square corners */
@import url("file://$DST/gtk-4.0/colors.css");
* { border-radius: 0; }
windowcontrols > button, headerbar .titlebutton { min-width: 0; min-height: 0; padding: 0; margin: 0; opacity: 0; -gtk-icon-size: 0; }
CSS
cp "$CONFIG/gtk-4.0/gtk.css" "$CONFIG/gtk-3.0/gtk.css"
sed -i -e '/-gtk-icon-size/s/ -gtk-icon-size: 0;//' -e '/@import/d' "$CONFIG/gtk-3.0/gtk.css"
# icons, cursor and font: only if installed (otherwise yours stay)
has_theme() { [[ -f $DATA/icons/$1/index.theme || -f /usr/share/icons/$1/index.theme ]]; }
ICONS="";  has_theme YAMIS-Nothing && ICONS=YAMIS-Nothing
CURSOR=""; has_theme Simp1e-Adw-Dark && CURSOR=Simp1e-Adw-Dark
FONT="";   fc-list : family 2>/dev/null | grep -i '^Inter' >/dev/null && FONT="Inter 10"
for v in 3.0 4.0; do
    {
        echo "[Settings]"
        echo "gtk-theme-name=MiShell"
        [[ -n $ICONS ]] && echo "gtk-icon-theme-name=$ICONS"
        [[ -n $FONT ]] && echo "gtk-font-name=$FONT"
        [[ -n $CURSOR ]] && printf 'gtk-cursor-theme-name=%s\ngtk-cursor-theme-size=24\n' "$CURSOR"
        echo "gtk-application-prefer-dark-theme=1"
        echo "gtk-decoration-layout=:"
        echo "gtk-enable-primary-paste=false"
    } > "$CONFIG/gtk-$v/settings.ini"
done

# the same through gsettings (GTK 4 / libadwaita read it). Never fatal: on a fresh system the
# schema may be missing, or there may be no session bus yet (installing from a TTY)
gs() { gsettings set org.gnome.desktop.interface "$@" 2>/dev/null || true; }
if command -v gsettings >/dev/null; then
    gs gtk-theme MiShell
    [[ -n $ICONS ]] && gs icon-theme "$ICONS"
    [[ -n $FONT ]] && gs font-name "$FONT"
    gs color-scheme prefer-dark
    gs accent-color red
fi
echo "GTK theme ready: $DST  (restart GTK apps to see it)"
