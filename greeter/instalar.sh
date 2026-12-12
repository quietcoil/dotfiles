#!/usr/bin/env bash
# Instala la pantalla de inicio de sesión de mi-shell (greetd + Quickshell) en lugar del
# gestor de inicio actual (SDDM, GDM, Plasma Login…). No desinstala nada.
#
#   sudo greeter/instalar.sh [fondo.png]      instalar (fondo opcional; sin él, negro)
#   sudo greeter/instalar.sh --uninstall      volver al gestor de inicio de antes
#   sudo greeter/instalar.sh -y …             sin preguntar
#
# Usa monitores, teclado y NVIDIA de tu ~/.config/hypr/local.lua.
# Si tras reiniciar no aparece: Ctrl+Alt+F3, entra con tu usuario y ejecuta  start-hyprland
set -euo pipefail

DEST=/etc/greetd/mi-shell
DOTO_URL='https://raw.githubusercontent.com/google/fonts/main/ofl/doto/Doto%5BROND,wght%5D.ttf'

say()  { printf '\033[1;31m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  !\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

yes=0 uninstall=0 wallpaper=""
for a in "$@"; do
    case $a in
        -y|--yes)    yes=1 ;;
        --uninstall) uninstall=1 ;;
        -h|--help)   sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        -*)          die "opción desconocida: $a (mira --help)" ;;
        *)           wallpaper=$a ;;
    esac
done

[[ $EUID -eq 0 ]] || die "ejecútalo con sudo"
USUARIO=${SUDO_USER:-}
[[ -n $USUARIO && $USUARIO != root ]] || die "ejecútalo con sudo desde tu usuario (no como root)"
HOME_U=$(getent passwd "$USUARIO" | cut -d: -f6)
SRC=$(dirname "$(readlink -f "$0")")

confirm() {
    ((yes)) && return 0
    read -rp "$1 [s/N] " r
    [[ $r == [sSyY]* ]] || { echo "Cancelado."; exit 1; }
}

# el gestor de inicio activo ahora (display-manager.service apunta a él)
current_dm() { basename "$(readlink /etc/systemd/system/display-manager.service 2>/dev/null)" 2>/dev/null || true; }

# ── desinstalar ──────────────────────────────────────────────────────────────
if ((uninstall)); then
    prev=$(cat "$DEST/previous-dm" 2>/dev/null || true)
    [[ -n $prev ]] || die "no sé cuál era el gestor de inicio anterior ($DEST/previous-dm no existe)"
    confirm "Volver a $prev y quitar la pantalla de mi-shell?"
    for f in /etc/greetd/config.toml /etc/pam.d/greetd; do
        [[ -f $f.orig ]] && mv -f "$f.orig" "$f" && say "restaurado $f"
    done
    systemctl disable greetd.service
    systemctl enable "$prev"
    rm -rf "$DEST"
    say "Listo: al reiniciar vuelve $prev."
    exit 0
fi

# ── comprobaciones (antes de tocar nada) ─────────────────────────────────────
command -v pacman >/dev/null || die "este script es para Arch Linux y derivadas (pacman)"
command -v start-hyprland >/dev/null || die "falta Hyprland (pacman -S hyprland)"
command -v qs >/dev/null || die "falta Quickshell (pacman -S quickshell)"
[[ -z $wallpaper || -f $wallpaper ]] || die "no existe el fondo: $wallpaper"

prev=$(current_dm)
echo "Esto va a:"
echo "  · instalar greetd y la pantalla de mi-shell en $DEST"
echo "  · reescribir /etc/greetd/config.toml y /etc/pam.d/greetd (copia en *.orig)"
if [[ -n $prev && $prev != greetd.service ]]; then
    echo "  · desactivar $prev y activar greetd (vuelta atrás: sudo $0 --uninstall)"
fi
confirm "¿Seguir?"

# ── instalar ─────────────────────────────────────────────────────────────────
say "greetd"
pacman -S --needed --noconfirm greetd

say "archivos en $DEST"
install -d -m 755 "$DEST"
install -m 644 "$SRC/shell.qml"    "$DEST/shell.qml"
install -m 644 "$SRC/hyprland.lua" "$DEST/hyprland.lua"
sed -i "s/readonly property string user: \".*\"/readonly property string user: \"$USUARIO\"/" "$DEST/shell.qml"
if [[ -f $HOME_U/.config/hypr/local.lua ]]; then
    install -m 644 "$HOME_U/.config/hypr/local.lua" "$DEST/local.lua"
else
    warn "no hay ~/.config/hypr/local.lua: monitor y teclado por defecto (./install.sh lo crea)"
fi
if [[ -n $wallpaper ]]; then
    install -m 644 "$wallpaper" "$DEST/wallpaper.png"
else
    rm -f "$DEST/wallpaper.png"
fi
[[ -n $prev && $prev != greetd.service ]] && echo "$prev" > "$DEST/previous-dm"

# Doto para todo el sistema (el usuario greeter no puede leer tu $HOME)
if ! fc-list : file | grep '/usr/share/fonts/.*Doto' >/dev/null; then
    say "fuente Doto"
    doto=$(find "$HOME_U/.local/share/fonts" -iname 'Doto*.ttf' -print -quit 2>/dev/null || true)
    if [[ -n $doto ]]; then
        install -D -m 644 "$doto" /usr/share/fonts/TTF/Doto.ttf
    elif ! curl -fsSL --create-dirs -o /usr/share/fonts/TTF/Doto.ttf "$DOTO_URL"; then
        warn "no se pudo descargar Doto: el reloj saldrá con otra fuente"
    fi
    fc-cache -f /usr/share/fonts/TTF
fi

say "/etc/greetd/config.toml"
[[ -f /etc/greetd/config.toml && ! -f /etc/greetd/config.toml.orig ]] && cp /etc/greetd/config.toml /etc/greetd/config.toml.orig
cat > /etc/greetd/config.toml <<EOF
[terminal]
vt = 1

[default_session]
command = "env HOME=/var/lib/greetd start-hyprland -- -c $DEST/hyprland.lua"
user = "greeter"
EOF

say "PAM (desbloquea KWallet al entrar, si está instalado)"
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

say "cambiar de gestor de inicio"
[[ -n $prev && $prev != greetd.service ]] && systemctl disable "$prev"
systemctl enable greetd.service

echo
say "Listo. Reinicia para verla."
echo "    Si no aparece: Ctrl+Alt+F3, entra con tu usuario y ejecuta  start-hyprland"
echo "    Para volver atrás:  sudo $0 --uninstall"
