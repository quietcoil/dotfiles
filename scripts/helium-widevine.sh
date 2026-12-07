#!/bin/sh
# DRM (Widevine) en Helium: copia el módulo del paquete AUR chromium-widevine al perfil
# de Helium. Chromium en Linux solo lo carga desde <perfil>/WidevineCdm/<versión>/ con el
# archivo latest-component-updated-widevine-cdm apuntando ahí (no desde /usr/lib).
# Volver a ejecutarlo cuando paru actualice chromium-widevine. Después, reiniciar Helium.
#   Requisito: paru -S chromium-widevine
set -eu
src=/usr/lib/chromium/WidevineCdm
dst="${XDG_CONFIG_HOME:-$HOME/.config}/net.imput.helium/WidevineCdm"

[ -f "$src/manifest.json" ] || { echo "Falta $src: instala chromium-widevine (paru -S chromium-widevine)" >&2; exit 1; }
ver="$(jq -r .version "$src/manifest.json")"

mkdir -p "$dst"
# quitar versiones viejas copiadas antes
find "$dst" -mindepth 1 -maxdepth 1 -type d ! -name "$ver" -exec rm -rf {} +
rm -rf "${dst:?}/$ver"
cp -r "$src" "$dst/$ver"
printf '{"Path":"%s"}' "$dst/$ver" > "$dst/latest-component-updated-widevine-cdm"
echo "Widevine $ver listo en $dst/$ver. Reinicia Helium (Ctrl+Shift+Q) y mira helium://components."
