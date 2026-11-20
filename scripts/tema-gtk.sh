#!/usr/bin/env bash
# Tema GTK "MiShell": las apps GTK/GNOME (Nautilus, pavucontrol, diálogos de archivos…)
# con la paleta EVA Nothing y esquinas cuadradas. Parte del tema "Frame" de Frameshell,
# sin modificarlo. Vuelve a ejecutarlo si cambias la paleta.
set -euo pipefail
SRC="$HOME/.local/share/themes/Frame"
DST="$HOME/.local/share/themes/MiShell"
[[ -d $SRC ]] || { echo "No encuentro $SRC"; exit 1; }

rm -rf "$DST"; cp -a "$SRC" "$DST"
sed -i 's/^Name=.*/Name=MiShell/' "$DST/index.theme" 2>/dev/null || true

# paleta Frame -> EVA Nothing
for f in "$DST"/gtk-3.0/*.css "$DST"/gtk-4.0/*.css; do
    sed -i \
        -e 's/accent_bg_color #ffffff/accent_bg_color #d71921/g'  -e 's/accent_fg_color #1a1a1a/accent_fg_color #ffffff/g' \
        -e 's/accent_color #ffffff/accent_color #ff3b45/g' \
        -e 's/--accent-bg-color: *#ffffff/--accent-bg-color: #d71921/g' -e 's/--accent-fg-color: *#1a1a1a/--accent-fg-color: #ffffff/g' \
        -e 's/--accent-color: *#ffffff/--accent-color: #ff3b45/g' \
        -e 's/#ff6b6b/#d71921/Ig' -e 's/#8fd694/#7fb03a/Ig' -e 's/#ffb454/#e28c2f/Ig' \
        -e 's/#1a1a1a/#0e0e0e/Ig' -e 's/#1f1f1f/#0a0a0a/Ig' -e 's/#1c1c1c/#0a0a0a/Ig' \
        -e 's/#222222/#1a1a1a/Ig' -e 's/#313131/#2a2a2a/Ig' \
        "$f"
done

# esquinas cuadradas en todo (brutalismo)
for v in 3.0 4.0; do
    cat >> "$DST/gtk-$v/gtk.css" <<'CSS'

/* mi-shell: todo cuadrado */
* { border-radius: 0; }
CSS
done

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
for v in 3.0 4.0; do
    cat > "$HOME/.config/gtk-$v/settings.ini" <<INI
[Settings]
gtk-theme-name=MiShell
gtk-icon-theme-name=YAMIS-Nothing
gtk-font-name=Inter 10
gtk-cursor-theme-name=Simp1e-Adw-Dark
gtk-cursor-theme-size=24
gtk-application-prefer-dark-theme=1
gtk-decoration-layout=:
gtk-enable-primary-paste=false
INI
done

if command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface gtk-theme MiShell
    gsettings set org.gnome.desktop.interface icon-theme YAMIS-Nothing
    gsettings set org.gnome.desktop.interface font-name "Inter 10"
    gsettings set org.gnome.desktop.interface color-scheme prefer-dark
    gsettings set org.gnome.desktop.interface accent-color red 2>/dev/null || true
fi
echo "Tema GTK listo: $DST  (reinicia las apps GTK para verlo)"
