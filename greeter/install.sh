#!/usr/bin/env bash
# Installs mi-shell's login screen (greetd + Quickshell) in place of the current display
# manager (SDDM, GDM, Plasma Login…). Nothing is uninstalled.
#
#   sudo greeter/install.sh [wallpaper.png]   install (wallpaper optional; without it, black)
#   sudo greeter/install.sh --uninstall       go back to the previous display manager
#   sudo greeter/install.sh -y …              don't ask
#
# Uses the monitors, keyboard and NVIDIA setting of your ~/.config/hypr/local.lua.
# If it doesn't show up after a reboot: Ctrl+Alt+F3, log in as yourself and run  start-hyprland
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
        -*)          die "unknown option: $a (see --help)" ;;
        *)           wallpaper=$a ;;
    esac
done

[[ $EUID -eq 0 ]] || die "run it with sudo"
OWNER=${SUDO_USER:-}
[[ -n $OWNER && $OWNER != root ]] || die "run it with sudo from your own user (not as root)"
OWNER_HOME=$(getent passwd "$OWNER" | cut -d: -f6)
SRC=$(dirname "$(readlink -f "$0")")

confirm() {
    ((yes)) && return 0
    read -rp "$1 [y/N] " r
    [[ $r == [yY]* ]] || { echo "Cancelled."; exit 1; }
}

# the display manager in use now (display-manager.service points to it)
current_dm() { basename "$(readlink /etc/systemd/system/display-manager.service 2>/dev/null)" 2>/dev/null || true; }

# ── uninstall ────────────────────────────────────────────────────────────────
if ((uninstall)); then
    [[ -d $DEST ]] || die "mi-shell's login screen isn't installed ($DEST doesn't exist)"
    # previous-dm is missing when there was no display manager (a system that booted to a TTY)
    prev=$(cat "$DEST/previous-dm" 2>/dev/null || true)
    confirm "Remove mi-shell's login screen and go back to ${prev:-the text console (TTY)}?"
    for f in /etc/greetd/config.toml /etc/pam.d/greetd; do
        [[ -f $f.orig ]] && mv -f "$f.orig" "$f" && say "restored $f"
    done
    systemctl disable greetd.service
    [[ -n $prev ]] && systemctl enable "$prev"
    rm -rf "$DEST"
    say "Done: after a reboot you get ${prev:-the text console (TTY)}."
    exit 0
fi

# ── checks (before touching anything) ────────────────────────────────────────
command -v pacman >/dev/null || die "this script is for Arch Linux and derivatives (pacman)"
command -v start-hyprland >/dev/null || die "Hyprland is missing (pacman -S hyprland)"
command -v qs >/dev/null || die "Quickshell is missing (pacman -S quickshell)"
[[ -z $wallpaper || -f $wallpaper ]] || die "wallpaper not found: $wallpaper"

prev=$(current_dm)
echo "This will:"
echo "  · install greetd and mi-shell's login screen in $DEST"
echo "  · rewrite /etc/greetd/config.toml and /etc/pam.d/greetd (copies in *.orig)"
if [[ -n $prev && $prev != greetd.service ]]; then
    echo "  · disable $prev and enable greetd (undo: sudo $0 --uninstall)"
else
    echo "  · enable greetd (undo: sudo $0 --uninstall)"
fi
confirm "Go ahead?"

# ── install ──────────────────────────────────────────────────────────────────
say "greetd"
pacman -S --needed --noconfirm greetd

say "files in $DEST"
install -d -m 755 "$DEST"
install -m 644 "$SRC/shell.qml"    "$DEST/shell.qml"
install -m 644 "$SRC/hyprland.lua" "$DEST/hyprland.lua"
sed -i "s/readonly property string user: \".*\"/readonly property string user: \"$OWNER\"/" "$DEST/shell.qml"
if [[ -f $OWNER_HOME/.config/hypr/local.lua ]]; then
    install -m 644 "$OWNER_HOME/.config/hypr/local.lua" "$DEST/local.lua"
else
    warn "no ~/.config/hypr/local.lua: default monitor and keyboard (./install.sh creates it)"
fi
if [[ -n $wallpaper ]]; then
    install -m 644 "$wallpaper" "$DEST/wallpaper.png"
else
    rm -f "$DEST/wallpaper.png"
fi
[[ -n $prev && $prev != greetd.service ]] && echo "$prev" > "$DEST/previous-dm"

# Doto system-wide (the greeter user can't read your $HOME)
if ! fc-list : file | grep '/usr/share/fonts/.*Doto' >/dev/null; then
    say "Doto font"
    doto=$(find "$OWNER_HOME/.local/share/fonts" -iname 'Doto*.ttf' -print -quit 2>/dev/null || true)
    if [[ -n $doto ]]; then
        install -D -m 644 "$doto" /usr/share/fonts/TTF/Doto.ttf
    elif ! curl -fsSL --create-dirs -o /usr/share/fonts/TTF/Doto.ttf "$DOTO_URL"; then
        warn "couldn't download Doto: the clock will use another font"
    fi
    fc-cache -f /usr/share/fonts/TTF
fi

say "/etc/greetd/config.toml"
[[ -f /etc/greetd/config.toml && ! -f /etc/greetd/config.toml.orig ]] && cp /etc/greetd/config.toml /etc/greetd/config.toml.orig
cat > /etc/greetd/config.toml <<CONF
[terminal]
vt = 1

[default_session]
command = "env HOME=/var/lib/greetd start-hyprland -- -c $DEST/hyprland.lua"
user = "greeter"
CONF

say "PAM (unlocks KWallet on login, if it's installed)"
[[ -f /etc/pam.d/greetd && ! -f /etc/pam.d/greetd.orig ]] && cp /etc/pam.d/greetd /etc/pam.d/greetd.orig
cat > /etc/pam.d/greetd <<'PAM'
#%PAM-1.0
auth        include     system-local-login
-auth       optional    pam_kwallet5.so
account     include     system-local-login
password    include     system-local-login
session     optional    pam_keyinit.so          force revoke
session     include     system-local-login
-session    optional    pam_kwallet5.so         auto_start
PAM

# the greeter user has "/" as its $HOME: give it a folder of its own for Hyprland's and
# Quickshell's cache (never change the owner of its $HOME, which is the root!)
install -d -o greeter -g greeter -m 700 /var/lib/greetd

say "switch display manager"
[[ -n $prev && $prev != greetd.service ]] && systemctl disable "$prev"
systemctl enable greetd.service

echo
say "Done. Reboot to see it."
echo "    If it doesn't show up: Ctrl+Alt+F3, log in as yourself and run  start-hyprland"
echo "    To undo:  sudo $0 --uninstall"
