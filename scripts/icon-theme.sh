#!/usr/bin/env bash
# Makes the "YAMIS-Nothing" icon theme: a copy of YAMIS in mi-shell's palette
# (white #f0f0f0 / black, red accent). mi-shell uses it in the dock and the launcher.
# Run it again after YAMIS updates. The original YAMIS is left alone.
set -euo pipefail
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
# YAMIS: your own copy in ~/.local/share/icons/YAMIS, or the AUR package (yamis-icon-theme-git)
SRC="$DATA/icons/YAMIS"
[[ -d $SRC ]] || SRC=/usr/share/icons/yet-another-monochrome-icon-set
DST="$DATA/icons/YAMIS-Nothing"
[[ -d $SRC ]] || { echo "Can't find YAMIS ($SRC)"; exit 1; }

rm -rf "$DST"
mkdir -p "$DST"                       # on a fresh system ~/.local/share/icons doesn't exist yet
# -L: a real copy even if YAMIS (or something in it) is a link, so the original is never edited
cp -aL "$SRC/." "$DST/"

# YAMIS colors -> palette
find "$DST" -type f -name '*.svg' -print0 | xargs -0 sed -i \
    -e 's/#d8dee9/#f0f0f0/Ig' -e 's/#d1d1d1/#f0f0f0/Ig' -e 's/#eeeeee/#f0f0f0/Ig' -e 's/#f5f5f5/#f0f0f0/Ig' \
    -e 's/#3b4252/#000000/Ig' \
    -e 's/#0099e5/#d71921/Ig' -e 's/#9c4444/#d71921/Ig'

sed -i -e 's/^Name=.*/Name=YAMIS-Nothing/' -e 's/^Comment=.*/Comment=YAMIS (by dirn) in the mi-shell palette/' "$DST/index.theme"

# icon names some apps ask for that YAMIS calls something else
alias() { [[ -e $DST/apps/scalable/$2.svg && ! -e $DST/apps/scalable/$1.svg ]] && ln -s "$2.svg" "$DST/apps/scalable/$1.svg" || true; }
alias helium-browser helium

rm -f "$DST/icon-theme.cache"
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -qf -t "$DST" || true
echo "Theme made: $DST ($(find "$DST" -name '*.svg' | wc -l) icons)"
