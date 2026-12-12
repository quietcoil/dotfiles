#!/usr/bin/env bash
# Removes the Plasma (KDE) desktop and leaves only Hyprland + mi-shell.
# Run it ONLY once you already log in through the new login screen (greeter/install.sh).
#
#   sudo scripts/remove-kde.sh
#
# The KDE apps used under Hyprland stay: Dolphin, Kate, Haruna, KCalc, Ark, Gwenview,
# Spectacle, KDE Connect, the system monitor, KWallet and the Qt style (Klassy + EVA Nothing).
# That's why some Plasma libraries stay installed (plasma-workspace, kwin): the Qt theme
# needs them, but they don't run.
# snap-pac takes a snapshot first: if something goes wrong, boot from it in Limine.
set -euo pipefail

[[ $EUID -eq 0 ]] || { echo "Run it with sudo."; exit 1; }
OWNER=${SUDO_USER:?Run it with sudo from your own user}
OWNER_HOME=$(getent passwd "$OWNER" | cut -d: -f6)

if systemctl is-enabled --quiet plasmalogin.service 2>/dev/null; then
    echo "Plasma Login is still active: install the new login screen first (greeter/install.sh) and reboot."
    exit 1
fi

# System Settings stays: the control center's SETTINGS button opens it
pacman -D --asexplicit systemsettings

pacman -Rns \
    plasma-desktop plasma-login-manager kdeplasma-addons kscreen kinfocenter \
    plasma-nm plasma-pa plasma-firewall plasma-thunderbolt plasma-browser-integration \
    konsole yakuake \
    cachyos-kde-settings cachyos-emerald-kde-theme-git cachyos-iridescent-kde cachyos-nord-kde-theme-git

# Yakuake's autostart (it won't be installed anymore)
rm -f "$OWNER_HOME/.config/autostart/org.kde.yakuake.desktop"

echo
echo "Done. Plasma is gone; Hyprland is your only desktop."
