#!/bin/sh
# DRM (Widevine) in Helium: copies the module from the chromium-widevine AUR package into
# Helium's profile. Chromium on Linux only loads it from <profile>/WidevineCdm/<version>/ with the
# latest-component-updated-widevine-cdm file pointing there (not from /usr/lib).
# Run it again when paru updates chromium-widevine. Then restart Helium.
#   Needs: paru -S chromium-widevine
set -eu
src=/usr/lib/chromium/WidevineCdm
dst="${XDG_CONFIG_HOME:-$HOME/.config}/net.imput.helium/WidevineCdm"

[ -f "$src/manifest.json" ] || { echo "Missing $src: install chromium-widevine (paru -S chromium-widevine)" >&2; exit 1; }
ver="$(jq -r .version "$src/manifest.json")"

mkdir -p "$dst"
# remove old versions copied before
find "$dst" -mindepth 1 -maxdepth 1 -type d ! -name "$ver" -exec rm -rf {} +
rm -rf "${dst:?}/$ver"
cp -r "$src" "$dst/$ver"
printf '{"Path":"%s"}' "$dst/$ver" > "$dst/latest-component-updated-widevine-cdm"
echo "Widevine $ver ready in $dst/$ver. Restart Helium (Ctrl+Shift+Q) and check helium://components."
