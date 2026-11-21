#!/usr/bin/env bash
# Quita el escritorio Plasma (KDE) y deja solo Hyprland + mi-shell.
# Ejecútalo SOLO cuando ya entres con la pantalla nueva (greeter/instalar.sh).
#
#   sudo bash ~/Projects/dotfiles/scripts/quitar-kde.sh
#
# Se quedan las apps KDE que usas en Hyprland: Dolphin, Kate, Haruna, KCalc, Ark, Gwenview,
# Spectacle, KDE Connect, monitor del sistema, KWallet y el estilo Qt (Klassy + EVA Nothing).
# Por eso siguen instaladas algunas bibliotecas de Plasma (plasma-workspace, kwin): las
# necesita el tema Qt, pero no se ejecutan.
# snap-pac hace una instantánea antes: si algo va mal, se arranca desde ella en Limine.
set -euo pipefail

[[ $EUID -eq 0 ]] || { echo "Ejecútalo con sudo."; exit 1; }
USUARIO=${SUDO_USER:?Ejecútalo con sudo desde tu usuario}
HOME_U=$(getent passwd "$USUARIO" | cut -d: -f6)

if systemctl is-enabled --quiet plasmalogin.service 2>/dev/null; then
    echo "Plasma Login sigue activo: instala antes la pantalla nueva (greeter/instalar.sh) y reinicia."
    exit 1
fi

# Ajustes del sistema se queda: lo abre el botón SETTINGS del centro de control
pacman -D --asexplicit systemsettings

pacman -Rns \
    plasma-desktop plasma-login-manager kdeplasma-addons kscreen kinfocenter \
    plasma-nm plasma-pa plasma-firewall plasma-thunderbolt plasma-browser-integration \
    konsole yakuake \
    cachyos-kde-settings cachyos-emerald-kde-theme-git cachyos-iridescent-kde cachyos-nord-kde-theme-git

# autoarranque de Yakuake (ya no estará instalado)
rm -f "$HOME_U/.config/autostart/org.kde.yakuake.desktop"

echo
echo "Hecho. Plasma ya no está; Hyprland es tu único escritorio."
