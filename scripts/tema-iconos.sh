#!/usr/bin/env bash
# Crea el tema de iconos "YAMIS-Nothing": una copia de YAMIS con los colores de la paleta
# de mi-shell (blanco #f0f0f0 / negro, acento rojo). mi-shell lo usa en el dock y el lanzador.
# Volver a ejecutarlo tras actualizar YAMIS. No toca el YAMIS original.
set -euo pipefail
# YAMIS: copia propia en ~/.local/share/icons/YAMIS, o el paquete del AUR (yamis-icon-theme-git)
SRC="$HOME/.local/share/icons/YAMIS"
[[ -d $SRC ]] || SRC=/usr/share/icons/yet-another-monochrome-icon-set
DST="$HOME/.local/share/icons/YAMIS-Nothing"
[[ -d $SRC ]] || { echo "No encuentro $SRC"; exit 1; }

rm -rf "$DST"
mkdir -p "$(dirname "$DST")"          # en un sistema nuevo ~/.local/share/icons aún no existe
cp -a "$SRC" "$DST"

# colores de YAMIS -> paleta
find "$DST" -type f -name '*.svg' -print0 | xargs -0 sed -i \
    -e 's/#d8dee9/#f0f0f0/Ig' -e 's/#d1d1d1/#f0f0f0/Ig' -e 's/#eeeeee/#f0f0f0/Ig' -e 's/#f5f5f5/#f0f0f0/Ig' \
    -e 's/#3b4252/#000000/Ig' \
    -e 's/#0099e5/#d71921/Ig' -e 's/#9c4444/#d71921/Ig'

sed -i -e 's/^Name=.*/Name=YAMIS-Nothing/' -e 's/^Comment=.*/Comment=YAMIS (by dirn) con la paleta de mi-shell/' "$DST/index.theme"

# nombres de icono que algunas apps piden y YAMIS llama de otra forma
alias() { [[ -e $DST/apps/scalable/$2.svg && ! -e $DST/apps/scalable/$1.svg ]] && ln -s "$2.svg" "$DST/apps/scalable/$1.svg" || true; }
alias helium-browser helium

rm -f "$DST/icon-theme.cache"
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -qf -t "$DST" || true
echo "Tema creado: $DST ($(find "$DST" -name '*.svg' | wc -l) iconos)"
