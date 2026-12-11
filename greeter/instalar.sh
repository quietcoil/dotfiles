#!/usr/bin/env bash
# Instala la pantalla de inicio de sesión de mi-shell (greetd + Quickshell) y la deja
# en lugar de Plasma Login Manager. No borra nada de KDE: eso es scripts/quitar-kde.sh.
#
#   sudo bash ~/Projects/dotfiles/greeter/instalar.sh
#
# Si no aparece: Ctrl+Alt+F3, entra con tu usuario y ejecuta start-hyprland
set -euo pipefail

[[ $EUID -eq 0 ]] || { echo "Ejecútalo con sudo."; exit 1; }
USUARIO=${SUDO_USER:?Ejecútalo con sudo desde tu usuario}
HOME_U=$(getent passwd "$USUARIO" | cut -d: -f6)
SRC=$(dirname "$(readlink -f "$0")")
DEST=/etc/greetd/mi-shell

echo "==> greetd"
pacman -S --needed --noconfirm greetd

echo "==> archivos en $DEST"
install -d -m 755 "$DEST"
install -m 644 "$SRC/shell.qml"    "$DEST/shell.qml"
install -m 644 "$SRC/hyprland.lua" "$DEST/hyprland.lua"
# Doto para todo el sistema (con fontconfig salen bien sus grosores, p. ej. Black del reloj)
install -D -m 644 "$HOME_U/.local/share/fonts/Doto.ttf" /usr/share/fonts/TTF/Doto.ttf
fc-cache -f /usr/share/fonts/TTF
install -m 644 "$HOME_U/.local/share/wallpapers/EVA-01-ascii.png"  "$DEST/EVA-01-ascii.png"
sed -i "s/readonly property string user: \".*\"/readonly property string user: \"$USUARIO\"/" "$DEST/shell.qml"

echo "==> /etc/greetd/config.toml"
[[ -f /etc/greetd/config.toml && ! -f /etc/greetd/config.toml.orig ]] && cp /etc/greetd/config.toml /etc/greetd/config.toml.orig
cat > /etc/greetd/config.toml <<EOF
[terminal]
vt = 1

[default_session]
command = "env HOME=/var/lib/greetd start-hyprland -- -c $DEST/hyprland.lua"
user = "greeter"
EOF

echo "==> PAM (desbloquea KWallet al entrar, como hacía Plasma Login)"
[[ -f /etc/pam.d/greetd && ! -f /etc/pam.d/greetd.orig ]] && cp /etc/pam.d/greetd /etc/pam.d/greetd.orig
cat > /etc/pam.d/greetd <<'EOF'
#%PAM-1.0
auth        include     system-local-login
-auth       optional    pam_kwallet5.so
account     include     system-local-login
password    include     system-local-login
session     optional    pam_keyinit.so          force revoke
session     include     system-local-login
-session    optional    pam_kwallet5.so         auto_start
EOF

# el usuario greeter tiene "/" como $HOME: le damos una carpeta propia para la caché de
# Hyprland y Quickshell (¡nunca cambiar el dueño de su $HOME, que es la raíz!)
install -d -o greeter -g greeter -m 700 /var/lib/greetd

echo "==> cambiar de gestor de inicio"
systemctl disable plasmalogin.service 2>/dev/null || true    # ya no existe si quitaste KDE
systemctl enable greetd.service

echo
echo "Listo. Reinicia para verla."
echo "Si algo falla y no aparece: Ctrl+Alt+F3, entra con tu usuario y ejecuta  start-hyprland"
