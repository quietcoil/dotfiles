#!/usr/bin/env bash
# Tema GTK "MiShell": las apps GTK/GNOME (pavucontrol, diálogos de archivos…)
# con la paleta EVA Nothing y esquinas cuadradas. Instala el tema y la configuración GTK.
set -euo pipefail
# El tema vive en el repo (gtk/MiShell); se copia a ~/.local/share/themes/MiShell.
# (Se creó a partir del tema "Frame" de Frameshell con la paleta EVA Nothing y todo cuadrado.)
SRC="$(cd "$(dirname "$0")/.." && pwd)/gtk/MiShell"
DST="$HOME/.local/share/themes/MiShell"
[[ -d $SRC ]] || { echo "No encuentro $SRC"; exit 1; }
rm -rf "$DST"; mkdir -p "$(dirname "$DST")"; cp -a "$SRC" "$DST"

# ~/.config/gtk-*: usar el tema, YAMIS-Nothing, Inter
mkdir -p "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0"
cat > "$HOME/.config/gtk-4.0/gtk.css" <<CSS
/* mi-shell: libadwaita no carga temas; este archivo le da la paleta y las esquinas cuadradas */
@import url("file://$DST/gtk-4.0/colors.css");
* { border-radius: 0; }
windowcontrols > button, headerbar .titlebutton { min-width: 0; min-height: 0; padding: 0; margin: 0; opacity: 0; -gtk-icon-size: 0; }
CSS
cp "$HOME/.config/gtk-4.0/gtk.css" "$HOME/.config/gtk-3.0/gtk.css"
sed -i -e '/-gtk-icon-size/s/ -gtk-icon-size: 0;//' -e '/@import/d' "$HOME/.config/gtk-3.0/gtk.css"
# iconos, cursor y fuente: solo si están instalados (si no, se quedan los que tengas)
hay_tema() { [[ -f $HOME/.local/share/icons/$1/index.theme || -f /usr/share/icons/$1/index.theme ]]; }
ICONOS=""; hay_tema YAMIS-Nothing && ICONOS=YAMIS-Nothing
CURSOR=""; hay_tema Simp1e-Adw-Dark && CURSOR=Simp1e-Adw-Dark
FUENTE=""; fc-list : family 2>/dev/null | grep -i '^Inter' >/dev/null && FUENTE="Inter 10"
for v in 3.0 4.0; do
    {
        echo "[Settings]"
        echo "gtk-theme-name=MiShell"
        [[ -n $ICONOS ]] && echo "gtk-icon-theme-name=$ICONOS"
        [[ -n $FUENTE ]] && echo "gtk-font-name=$FUENTE"
        [[ -n $CURSOR ]] && printf 'gtk-cursor-theme-name=%s\ngtk-cursor-theme-size=24\n' "$CURSOR"
        echo "gtk-application-prefer-dark-theme=1"
        echo "gtk-decoration-layout=:"
        echo "gtk-enable-primary-paste=false"
    } > "$HOME/.config/gtk-$v/settings.ini"
done

if command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface gtk-theme MiShell
    [[ -n $ICONOS ]] && gsettings set org.gnome.desktop.interface icon-theme "$ICONOS"
    [[ -n $FUENTE ]] && gsettings set org.gnome.desktop.interface font-name "$FUENTE"
    gsettings set org.gnome.desktop.interface color-scheme prefer-dark
    gsettings set org.gnome.desktop.interface accent-color red 2>/dev/null || true
fi
echo "Tema GTK listo: $DST  (reinicia las apps GTK para verlo)"
