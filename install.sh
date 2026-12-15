#!/usr/bin/env bash
# mi-shell installer — for a fresh CachyOS / Arch desktop, or an existing one.
#
#   ./install.sh                 pick what to install on a checklist screen, then install it
#   ./install.sh --yes           no questions: install the defaults (marked ■ on the screen)
#   ./install.sh --dry-run       show the plan, change nothing
#   ./install.sh --no-packages   only link the configs (install packages yourself)
#   ./install.sh --uninstall     remove the links and restore your backups (keeps packages)
#   ./install.sh --list          list every item with its packages
#
#   --only a,b   exactly these items      --with a,b   defaults plus these     --without a,b
#
# Packages come from the official repos with pacman (with a full -Syu, as Arch requires) and
# from the AUR with paru, which is set up first if missing. Configs are symlinked from this repo;
# any file in the way is moved to <file>.mi-shell.bak. Asks for your password once, for pacman.
set -euo pipefail

REPO=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
BAK=.mi-shell.bak
CREATED=${XDG_STATE_HOME:-$HOME/.local/state}/mi-shell/created-files   # see keep()
DOTO_URL='https://raw.githubusercontent.com/google/fonts/main/ofl/doto/Doto%5BROND,wght%5D.ttf'

# ── output ────────────────────────────────────────────────────────────────────
if [[ -t 1 ]]; then
    if [[ ${COLORTERM:-} =~ truecolor|24bit ]]; then
        A=$'\e[38;2;215;25;33m' OK=$'\e[38;2;127;176;58m' DIM=$'\e[38;2;128;128;128m'
    else
        A=$'\e[31m' OK=$'\e[32m' DIM=$'\e[2m'
    fi
    Y=$'\e[33m' B=$'\e[1m' N=$'\e[0m'
else
    A='' OK='' DIM='' Y='' B='' N=''
fi
if [[ ${TERM:-} == linux ]]; then ON='#' OFF='-' HR='-' UPDN='up/down' YESG='yes' NOG='no'
else ON='■' OFF='□' HR='─' UPDN='↑↓' YESG='✓' NOG='—'; fi
say()  { printf '%s==>%s %s%s%s\n' "$A" "$N" "$B" "$*" "$N"; }
step() { printf '    %s%s%s\n' "$OK" "$*" "$N"; }
skip() { printf '    %s%s%s\n' "$DIM" "$*" "$N"; }
warn() { printf '    %s! %s%s\n' "$Y" "$*" "$N" >&2; }
die()  { printf '%serror:%s %s\n' "$A" "$N" "$*" >&2; exit 1; }
tilde() { printf '%s' "${1/#"$HOME"/\~}"; }
have() { command -v "$1" >/dev/null; }
# (grep without -q: with pipefail, an early exit would make fc-list fail on SIGPIPE)
font() { fc-list : family 2>/dev/null | grep -i -- "$1" >/dev/null; }

# ── the system ────────────────────────────────────────────────────────────────
# (SYSROOT: only for tests, to read a fake /etc, /sys and /proc)
R=${SYSROOT:-}
OS_NAME=Linux IS_CACHY=0
if [[ -r $R/etc/os-release ]]; then
    OS_NAME=$(. "$R/etc/os-release"; echo "${PRETTY_NAME:-${NAME:-Linux}}")
    [[ $(. "$R/etc/os-release"; echo "${ID:-} ${ID_LIKE:-}") == *cachyos* ]] && IS_CACHY=1
fi
ARCH_LIKE=0; have pacman && ARCH_LIKE=1

# ── hardware (from sysfs: works before anything is installed) ────────────────
# GPUs: all of them (hybrid laptops have two). vendor 10de NVIDIA, 1002 AMD, 8086 Intel
declare -A HAS=()
NV_OPEN=0               # an NVIDIA card new enough (Turing+, device ≥ 0x1e00) for the open driver
NV_OLD=0
for d in "$R"/sys/class/drm/card*/device; do
    [[ $d =~ /card[0-9]+/device$ && -r $d/vendor ]] || continue
    case $(<"$d/vendor") in
        0x10de) HAS[nvidia]=1
                if (( $(<"$d/device") >= 0x1e00 )); then NV_OPEN=1; else NV_OLD=1; fi ;;
        0x1002) HAS[amd]=1 ;;
        0x8086) HAS[intel]=1 ;;
    esac
done
GPU=other
for v in nvidia amd intel; do [[ -n ${HAS[$v]:-} ]] && { GPU=$v; break; }; done
GPU_NAME=${GPU^^}
if have lspci; then
    GPU_NAME=$(lspci 2>/dev/null | grep -iE 'vga|3d controller' | grep -iE "${GPU/other/.}" | head -n1 \
               | sed -E 's/.*: //; s/ \(rev .*//; s/^(NVIDIA Corporation|Advanced Micro Devices, Inc\.|Intel Corporation) //' || true)
    GPU_NAME=${GPU_NAME:-${GPU^^}}
fi
VIRT=$(systemd-detect-virt 2>/dev/null || true); [[ -n $VIRT ]] || VIRT=none
[[ $VIRT != none ]] && GPU_NAME="$VIRT VM"
BT=0;     compgen -G "$R/sys/class/bluetooth/hci*" >/dev/null && BT=1
LAPTOP=0
if compgen -G "$R/sys/class/backlight/*" >/dev/null; then LAPTOP=1; fi
for b in "$R"/sys/class/power_supply/*; do [[ -r $b/type && $(<"$b/type") == Battery && ! -e $b/scope ]] && LAPTOP=1; done
# the display manager that starts at boot, if any (none: you log in on the text console)
DM=$(readlink "$R/etc/systemd/system/display-manager.service" 2>/dev/null || true); DM=${DM##*/}
UCODE=""
case $(grep -m1 vendor_id "$R/proc/cpuinfo" 2>/dev/null) in
    *GenuineIntel*) UCODE=intel-ucode ;;
    *AuthenticAMD*) UCODE=amd-ucode ;;
esac
[[ $VIRT != none ]] && UCODE=""

case $GPU in nvidia) OLLAMA=ollama-cuda ;; amd) OLLAMA=ollama-rocm ;; *) OLLAMA=ollama ;; esac
TESS=tesseract-data-eng; [[ ${LANG:-} == es* ]] && TESS+=" tesseract-data-spa"

# graphics drivers. CachyOS: its own detector (chwd) picks the right profile, as its installer does.
# Arch: the packages for each GPU found (NVIDIA: open driver, DKMS, headers for each installed kernel)
CHWD=0 CHWD_TODO=0
if ((IS_CACHY)) && have chwd; then
    CHWD=1
    chwd --list-installed 2>/dev/null | grep -E '│ [a-z0-9-]+ +┆' >/dev/null || CHWD_TODO=1
fi
DRV_PKGS="$UCODE" DRV_NOTE=""
if ((CHWD)); then
    DRV_NOTE="CachyOS: chwd installs the right driver for each GPU (as the CachyOS installer does)$( ((CHWD_TODO)) || echo "; a driver profile is already installed")."
elif [[ $VIRT != none ]]; then
    DRV_PKGS+=" mesa"; DRV_NOTE="Virtual machine: Mesa (virtio / QXL)."
else
    got=()
    [[ -n ${HAS[intel]:-} ]] && { DRV_PKGS+=" mesa vulkan-intel intel-media-driver"; got+=(Intel); }
    [[ -n ${HAS[amd]:-} ]]   && { DRV_PKGS+=" mesa vulkan-radeon"; got+=(AMD); }
    if ((NV_OPEN)); then
        got+=("NVIDIA (open driver)")
        DRV_PKGS+=" nvidia-open-dkms nvidia-utils"
        if have pacman; then
            # headers for every installed kernel: each one leaves its package name in /usr/lib/modules/*/pkgbase
            kernels=$(cat /usr/lib/modules/*/pkgbase 2>/dev/null | sort -u || true)
            for k in $kernels; do DRV_PKGS+=" $k-headers"; done
        fi
    fi
    ((NV_OLD)) && DRV_NOTE="This NVIDIA card is older than the open driver supports: install its legacy driver by hand (wiki.archlinux.org/title/NVIDIA). "
    ((${#got[@]})) && DRV_NOTE+="For your $(IFS=+; echo "${got[*]}" | sed 's/+/ + /g') graphics."
fi
DRV_PKGS=${DRV_PKGS# }

HYPR_VER=""
have Hyprland && HYPR_VER=$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1 || true)

# ── items ─────────────────────────────────────────────────────────────────────
# id | group | on by default | packages | title | description
# (configured in this order: icons come before gtk, whose settings only name installed themes)
# Packages found in the official repos go to pacman; the rest come from the AUR (paru).
ITEMS_TABLE="
base|BASE|1|hyprland quickshell kitty hyprpolkitagent xdg-desktop-portal-hyprland qt6-wayland wl-clipboard jq curl git playerctl pipewire pipewire-pulse wireplumber libpulse libnotify xdg-user-dirs ttf-jetbrains-mono-nerd|Desktop|Required: the rest builds on it. Hyprland and Quickshell (bar, dock, launcher, notifications, control center, lock screen, overview, media keys), with audio (PipeWire) and kitty, the terminal the shell opens for updates, projects and commands. Links the shell and Hyprland configs and writes ~/.config/hypr/local.lua for this machine (keyboard layout and GPU detected).
paru|BASE|1|paru|AUR helper (paru)|Installs the packages marked AUR below. CachyOS ships it; on plain Arch it is built from the AUR (paru-bin). Without it, AUR items are skipped.
drivers|HARDWARE|1|$DRV_PKGS|Graphics drivers|$DRV_NOTE Also the CPU microcode ($UCODE). A reboot loads new drivers.
bluetooth|HARDWARE|$BT|bluez bluez-utils|Bluetooth|$( ((BT)) && echo "Adapter found." || echo "No adapter found: leave it off unless you'll plug one in.") Bluetooth service and the Bluetooth section in the control center (pair, connect, battery of your headphones).
laptop|HARDWARE|$LAPTOP|brightnessctl upower|Laptop|$( ((LAPTOP)) && echo "Laptop detected." || echo "No battery or backlight found.") Battery in the bar (warning at 10 %) and the brightness keys, with the on-screen bar.
kitty|LOOK|1||Terminal theme|kitty config in the shell's palette, with the accent color you pick in Super+I.
fonts|LOOK|1|inter-font|Fonts|Doto (the dot-matrix clock and titles, downloaded from Google Fonts) and Inter for the interface.
fontconfig|LOOK|1||Font defaults|Makes Inter and JetBrains Mono Nerd Font the system-wide defaults (sans and monospace), with tuned rendering. Leave it off to keep your own defaults.
cursor|LOOK|1|xcursor-simp1e-adw-dark|Cursor|Simp1e Adwaita Dark cursor.
icons|LOOK|1|yamis-icon-theme-git|Icons|YAMIS monochrome icons, recolored to the shell's palette (YAMIS-Nothing). Used in the dock and the launcher; without them, app icons are shown in black and white.
gtk|LOOK|1||GTK theme|MiShell theme for GTK 3/4 apps: same palette, square corners, dark.
screenshots|FEATURES|1|grim slurp|Screenshots|Print: full screen · Super+Shift+S: a region. Saved to Pictures/Screenshots and copied to the clipboard.
clipboard|FEATURES|1|cliphist wl-clip-persist|Clipboard history|# in the launcher and in the notes panel, with images. Copied text also survives closing the app it came from.
idle|FEATURES|1|hypridle|Auto lock|Locks after 10 minutes, turns the screen off after 15, and locks before suspending. Videos and games keep it awake.
network|FEATURES|1|networkmanager|Network panel|Wi-Fi, connections and VPN toggles in the control center (NetworkManager, the CachyOS default).
ascii|FEATURES|1||ASCII wallpapers|Super+W turns the wallpaper into colored ASCII art that prints itself line by line, like a 3D printer. Draws the wallpaper with glyphcast, built from source into ~/.local/bin (installs Rust if missing). Without it, the plain wallpaper.
monitor|FEATURES|1|btop|System monitor|Click on the CPU/GPU/RAM sensors or MONITOR in the control center. Opens your own system monitor if you have one (Plasma, GNOME, Mission Center), otherwise btop.
spectrum|FEATURES|1|cava|Audio spectrum|Live spectrum next to the song in the bar and the music panel.
night|FEATURES|1|hyprsunset|Night light|Warmer screen at night, from the control center (temperature in Super+I).
annotate|FEATURES|1|satty grim slurp|Annotate screenshots|Super+Shift+E: select a region and draw, blur or crop on it. Also an EDIT button on every screenshot.
ocr|FEATURES|1|tesseract $TESS grim slurp|Text from screen (OCR)|Super+Shift+T: select a region and copy the text in it.
picker|FEATURES|1|hyprpicker|Color picker|Super+Shift+P: copy the color of any pixel.
search|FEATURES|1|fd libqalculate|Launcher extras|File search (/ in the launcher) and calculator with unit and currency conversion (=).
record|FEATURES|1|wf-recorder|Screen recording|Super+Shift+R, with desktop audio. Uses the NVIDIA encoder if there is one, the CPU otherwise.
gaming|FEATURES|0|mangohud power-profiles-daemon|Gaming|Game mode (Super+Shift+G) also puts the CPU on the performance power profile while you play. MangoHud caps games at 60 FPS (Shift_L+F1: no cap) so voice chat and a Discord stream don't stutter; add mangohud %command% to a game's Steam launch options. Overlay hidden, Shift_R+F12 shows it.
updates|FEATURES|1|pacman-contrib|Update count|Pending updates in the bar (repos + AUR); click to update.
audio|FEATURES|1|pavucontrol sound-theme-freedesktop|Audio extras|Full audio mixer (AUDIO in the control center) and notification sounds.
claude|AI|0|claude-code|Claude chat|Super+A: quick questions to Claude from the bar. Needs a Claude account (run claude once to log in).
ollama|AI|0|$OLLAMA|Local AI chat|A local model in the same chat ($OLLAMA for your GPU). Starts the Ollama service; then run: ollama pull qwen2.5:7b (about 5 GB).
hooks|AI|0||Claude Code notifications|One card per Claude Code agent: done / needs you, with a button to jump to its window. Merged into ~/.claude/settings.json.
greeter|SYSTEM|$([[ -z $DM ]] && echo 1 || echo 0)|greetd|Login screen|$([[ -z $DM ]] && echo "No login screen found: right now you log in on the text console." || echo "Current one: ${DM%.service}.") Replaces it with mi-shell's, twin of the lock screen. Asks before switching; undo with greeter/install.sh --uninstall.
bt-session|SYSTEM|0||Keep Bluetooth on logout|Headphones stay connected when you log out or switch session (WirePlumber setting + loginctl linger).
dolphin|APPS|0|dolphin|Dolphin|The file manager I use (Super+E).
helium|APPS|0|helium-browser-bin python-pillow|Helium|The browser I use (Super+B). Chromium-based, no ads or tracking. With a theme that follows your accent and wallpaper.
spotify|APPS|0|spotify-launcher|Spotify|Shown in the bar and the music panel, with search.
vesktop|APPS|0|vesktop-bin python-pillow|Vesktop|Discord with Vencord. With a theme in the shell's look that follows your accent and wallpaper.
"
IDS=()
declare -A GROUP DEF PKGS TITLE DESC SEL
while IFS='|' read -r id grp def pk ti de; do
    [[ -n $id ]] || continue
    IDS+=("$id"); GROUP[$id]=$grp DEF[$id]=$def PKGS[$id]=$pk TITLE[$id]=$ti DESC[$id]=$de SEL[$id]=$def
done <<<"$ITEMS_TABLE"
LOCKED=base

# which packages exist in the repos / are installed (one pacman call each)
declare -A INREPO INSTALLED
if ((ARCH_LIKE)); then
    all=$(printf '%s ' "${PKGS[@]}")
    # shellcheck disable=SC2086
    while read -r p; do INREPO[$p]=1; done < <(pacman -Si $all 2>/dev/null | awk '/^Name/ {print $3}')
    while read -r p; do INSTALLED[$p]=1; done < <(pacman -Qq 2>/dev/null)
fi
is_aur() { local p; for p in ${PKGS[$1]}; do [[ -z ${INREPO[$p]:-} ]] && return 0; done; return 1; }
is_installed() {
    local p
    [[ $1 == drivers ]] && ((CHWD_TODO)) && return 1
    [[ -n ${PKGS[$1]} ]] || return 1
    for p in ${PKGS[$1]}; do [[ -n ${INSTALLED[$p]:-} ]] || return 1; done
}

# ── options ───────────────────────────────────────────────────────────────────
DRY=0 UNINSTALL=0 YES=0 PACKAGES=1 MODE=interactive
valid() { [[ -n ${TITLE[$1]+x} ]] || die "unknown item: $1 (see --list)"; }
setlist() { local v=$1 id; shift; for id in $(tr ',' ' ' <<<"$*"); do valid "$id"; SEL[$id]=$v; done; }
usage() { sed -n '2,17p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }
list_items() {
    local id g=""
    for id in "${IDS[@]}"; do
        [[ ${GROUP[$id]} != "$g" ]] && { g=${GROUP[$id]}; printf '\n%s// %s%s\n' "$A" "$g" "$N"; }
        printf '  %s %-12s %-26s %s%s%s\n' "$( ((DEF[$id])) && echo "$ON" || echo "$OFF")" "$id" "${TITLE[$id]}" "$DIM" "${PKGS[$id]:-—}" "$N"
    done
    printf '\n%s = selected by default (hardware items: when that hardware was found)\n' "$ON"
}
while (($#)); do
    case $1 in
        -n|--dry-run)    DRY=1 ;;
        -y|--yes)        YES=1; MODE=defaults ;;
        --no-packages)   PACKAGES=0 ;;
        --uninstall)     UNINSTALL=1 ;;
        --only)          [[ -n ${2:-} ]] || die "--only needs a list"
                         for id in "${IDS[@]}"; do SEL[$id]=0; done; setlist 1 "$2"; MODE=list; shift ;;
        --with)          [[ -n ${2:-} ]] || die "--with needs a list";    setlist 1 "$2"; MODE=list; shift ;;
        --without)       [[ -n ${2:-} ]] || die "--without needs a list"; setlist 0 "$2"; MODE=list; shift ;;
        --list)          list_items; exit 0 ;;
        -h|--help)       usage; exit 0 ;;
        *)               die "unknown option: $1 (see --help)" ;;
    esac
    shift
done
[[ $(id -u) -ne 0 ]] || die "run it as your user, not root (it asks for sudo when it needs it)"
[[ -t 0 && -t 1 ]] || { [[ $MODE == interactive ]] && MODE=defaults; YES=1; }
run() { ((DRY)) || "$@"; }

# ── checklist screen ──────────────────────────────────────────────────────────
tui_restore() { printf '\e[?25h\e[?1049l'; stty echo 2>/dev/null || true; }
tui() {
    local cur=1 top=0 key rest rows cols i id g line mark tag desc out
    local -a lines=()      # what each screen row shows: "g:GROUP" or "i:id"
    g=""
    for id in "${IDS[@]}"; do
        [[ ${GROUP[$id]} != "$g" ]] && { g=${GROUP[$id]}; lines+=("g:$g"); }
        lines+=("i:$id")
    done
    trap 'tui_restore; exit 130' INT TERM
    printf '\e[?1049h\e[?25l'
    while true; do
        rows=$(tput lines 2>/dev/null || echo 30); cols=$(tput cols 2>/dev/null || echo 90)
        ((cols > 100)) && cols=100
        local view=$((rows - 12)); ((view < 5)) && view=5
        ((cur < top)) && top=$cur
        ((cur >= top + view)) && top=$((cur - view + 1))
        ((top > 0)) && [[ ${lines[top-1]} == g:* && $cur -eq $top ]] && top=$((top - 1))

        out=$'\e[H\e[2J'
        out+=$(printf ' %s%sMI-SHELL%s %s// INSTALLER%s' "$B" "$A" "$N" "$DIM" "$N")
        out+=$(printf '%*s' $((cols - 32)) "")$(printf '%s[ 01 ] SELECT%s\n' "$DIM" "$N")$'\n'
        out+=$(printf ' %s%s · %s · Bluetooth %s · %s · paru %s · Hyprland %s%s\n' "$DIM" "$OS_NAME" "$GPU_NAME" \
            "$( ((BT)) && echo "$YESG" || echo "$NOG")" "$( ((LAPTOP)) && echo laptop || echo desktop)" \
            "$(have paru && echo "$YESG" || echo "$NOG")" "${HYPR_VER:-not installed}" "$N")$'\n'
        out+=" $DIM$(printf -- "$HR%.0s" $(seq 1 $((cols - 2))))$N"$'\n'
        for ((i = top; i < top + view && i < ${#lines[@]}; i++)); do
            line=${lines[i]}
            if [[ $line == g:* ]]; then
                out+=$(printf '  %s// %s%s' "$A" "${line#g:}" "$N")$'\n'; continue
            fi
            id=${line#i:}
            if [[ $id == "$LOCKED" ]]; then mark="[$ON]"
            elif ((SEL[$id])); then mark="[${A}${ON}${N}]"
            else mark="[ ]"; fi
            tag=""
            is_installed "$id" && tag="installed"
            [[ -z $tag ]] && is_aur "$id" && tag="AUR"
            [[ $id == "$LOCKED" ]] && tag="required"
            if ((i == cur)); then
                out+=$(printf ' %s>%s %s %s%-28s%s %s%s%s' "$A" "$N" "$mark" "$B" "${TITLE[$id]}" "$N" "$DIM" "$tag" "$N")$'\n'
            else
                out+=$(printf '   %s %-28s %s%s%s' "$mark" "${TITLE[$id]}" "$DIM" "$tag" "$N")$'\n'
            fi
        done
        for ((; i < top + view; i++)); do out+=$'\n'; done
        out+=" $DIM$(printf -- "$HR%.0s" $(seq 1 $((cols - 2))))$N"$'\n'
        id=${lines[cur]#i:}
        desc=$(fold -s -w $((cols - 4)) <<<"${DESC[$id]}" | head -n 4 | sed 's/^/  /')
        out+="$desc"$'\n'
        [[ -n ${PKGS[$id]} ]] && out+=$(printf '  %spackages: %s%s' "$DIM" "${PKGS[$id]}" "$N")$'\n'
        out+=$'\n'$(printf "  %s$UPDN%s move  %sspace%s select  %sd%s defaults  %sa%s all  %sn%s none  %senter%s continue  %sq%s quit" \
            "$B" "$N" "$B" "$N" "$B" "$N" "$B" "$N" "$B" "$N" "$B" "$N" "$B" "$N")
        printf '%s' "$out"

        IFS= read -rsn1 key || key=q
        if [[ $key == $'\e' ]]; then
            IFS= read -rsn2 -t 0.05 rest || rest=""
            key+=$rest
        fi
        case $key in
            $'\e[A'|k) i=$cur; while ((i > 0)); do i=$((i - 1)); [[ ${lines[i]} == i:* ]] && { cur=$i; break; }; done ;;
            $'\e[B'|j) i=$cur; while ((i < ${#lines[@]} - 1)); do i=$((i + 1)); [[ ${lines[i]} == i:* ]] && { cur=$i; break; }; done ;;
            ' '|x)     [[ $id != "$LOCKED" ]] && SEL[$id]=$((1 - SEL[$id])) ;;
            d)         for id in "${IDS[@]}"; do SEL[$id]=${DEF[$id]}; done ;;
            a)         for id in "${IDS[@]}"; do SEL[$id]=1; done ;;
            n)         for id in "${IDS[@]}"; do SEL[$id]=0; done ;;
            '')        break ;;
            q|$'\e')   tui_restore; echo "Cancelled. Nothing was changed."; exit 1 ;;
        esac
    done
    tui_restore
    trap - INT TERM
}

# ── primitives ────────────────────────────────────────────────────────────────
# move whatever is at $1 out of the way (first backup keeps the plain .mi-shell.bak name)
backup() {
    local dst=$1 to=$1$BAK
    [[ -e $to || -L $to ]] && to=$1$BAK.$(date +%Y%m%d-%H%M%S)
    step "backup  $(tilde "$dst") → $(basename "$to")"
    run mv "$dst" "$to"
}

# symlink repo file $1 to $2
link() {
    local src=$REPO/$1 dst=$2
    [[ -e $src ]] || die "missing in repo: $1"
    if [[ -L $dst && $(readlink -f "$dst") == "$(readlink -f "$src")" ]]; then
        skip "ok      $(tilde "$dst")"; return
    fi
    [[ -e $dst || -L $dst ]] && backup "$dst"
    step "link    $(tilde "$dst") → $1"
    run mkdir -p "$(dirname "$dst")"
    run ln -s "$src" "$dst"
}

# undo link(): remove our symlink, put the first backup back
unlink_() {
    local src=$REPO/$1 dst=$2
    if [[ -L $dst && $(readlink -f "$dst") == "$(readlink -f "$src")" ]]; then
        step "remove  $(tilde "$dst")"
        run rm "$dst"
        if [[ -e $dst$BAK || -L $dst$BAK ]]; then
            step "restore $(tilde "$dst")"
            run mv "$dst$BAK" "$dst"
        fi
    else
        skip "skip    $(tilde "$dst") (not linked to this repo)"
    fi
}

# files rewritten in place: the first time, back up yours, or note that it didn't exist
# (in $CREATED) so that --uninstall deletes it instead of restoring something
created() { [[ -f $CREATED ]] && grep -Fx -- "$1" "$CREATED" >/dev/null; }
keep() {
    [[ -e $1$BAK ]] && return 0
    created "$1" && return 0
    if [[ -f $1 ]]; then
        step "backup  $(tilde "$1") → $(basename "$1")$BAK"
        run cp -a "$1" "$1$BAK"
    elif ! ((DRY)); then
        mkdir -p "$(dirname "$CREATED")"; printf '%s\n' "$1" >> "$CREATED"
    fi
}
restore() {
    if [[ -e $1$BAK ]]; then
        step "restore $(tilde "$1")"; run mv -f "$1$BAK" "$1"
    elif created "$1"; then
        step "remove  $(tilde "$1")"
        ((DRY)) && return
        rm -f "$1"
        grep -Fxv -- "$1" "$CREATED" > "$CREATED.tmp" || true
        mv "$CREATED.tmp" "$CREATED"
    fi
}

# ── packages ──────────────────────────────────────────────────────────────────
REPO_PKGS=() AUR_PKGS=()
plan_packages() {
    local id p
    declare -A seen=()
    for id in "${IDS[@]}"; do
        ((SEL[$id])) || continue
        for p in ${PKGS[$id]}; do
            [[ -n ${seen[$p]:-} || -n ${INSTALLED[$p]:-} ]] && continue
            seen[$p]=1
            if [[ -n ${INREPO[$p]:-} ]]; then REPO_PKGS+=("$p"); else AUR_PKGS+=("$p"); fi
        done
    done
    # paru itself: from the repos (CachyOS) or bootstrapped from the AUR (plain Arch)
    local i
    for i in "${!AUR_PKGS[@]}"; do [[ ${AUR_PKGS[i]} == paru ]] && unset 'AUR_PKGS[i]'; done
    AUR_PKGS=("${AUR_PKGS[@]}")
}

sudo_keepalive() {
    sudo -v || die "sudo is needed to install packages"
    ( while kill -0 "$$" 2>/dev/null; do sudo -n true 2>/dev/null; sleep 50; done ) &
}

bootstrap_paru() {
    have paru && return 0
    if [[ -n ${INREPO[paru]:-} ]]; then
        sudo pacman -S --needed --noconfirm paru
        return
    fi
    say "Building paru from the AUR"
    sudo pacman -S --needed --noconfirm base-devel git
    local tmp; tmp=$(mktemp -d)
    git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
    (cd "$tmp/paru-bin" && makepkg -si --noconfirm)
    rm -rf "$tmp"
}

install_packages() {
    if ((${#REPO_PKGS[@]})); then
        say "Installing ${#REPO_PKGS[@]} packages from the repos (pacman -Syu)"
        if ((YES)); then sudo pacman -Syu --needed --noconfirm "${REPO_PKGS[@]}"
        else sudo pacman -Syu --needed "${REPO_PKGS[@]}"; fi
    fi
    if ((SEL[paru])); then bootstrap_paru; fi
    if ((${#AUR_PKGS[@]})); then
        if ! have paru; then
            warn "no AUR helper: skipped ${AUR_PKGS[*]}"
            return 0
        fi
        say "Installing ${#AUR_PKGS[@]} packages from the AUR (paru)"
        # an AUR package failing (a build error, a PKGBUILD you declined) doesn't stop the rest
        local ok=1
        if ((YES)); then paru -S --needed --noconfirm --skipreview "${AUR_PKGS[@]}" || ok=0
        else paru -S --needed "${AUR_PKGS[@]}" || ok=0; fi
        ((ok)) || { warn "some AUR packages were not installed: ${AUR_PKGS[*]}"; FAILED+=("AUR packages"); }
    fi
}

# ── configs ───────────────────────────────────────────────────────────────────
# repo path → home path
# shellcheck disable=SC2034  # read through a nameref in links()
declare -A LINKS_base=( [quickshell/mi-shell]=$CONFIG/quickshell/mi-shell [hypr/hyprland.lua]=$CONFIG/hypr/hyprland.lua )
# shellcheck disable=SC2034
declare -A LINKS_idle=( [hypr/hypridle.conf]=$CONFIG/hypr/hypridle.conf )
# shellcheck disable=SC2034
declare -A LINKS_kitty=( [kitty/kitty.conf]=$CONFIG/kitty/kitty.conf )
# shellcheck disable=SC2034
declare -A LINKS_fontconfig=( [fontconfig/fonts.conf]=$CONFIG/fontconfig/fonts.conf )
# shellcheck disable=SC2034
declare -A LINKS_gaming=( [mangohud/MangoHud.conf]=$CONFIG/MangoHud/MangoHud.conf )
# shellcheck disable=SC2034
declare -A LINKS_btsession=( [wireplumber/wireplumber.conf.d/90-bluetooth-session.conf]=$CONFIG/wireplumber/wireplumber.conf.d/90-bluetooth-session.conf )
links() {   # $1 = item, $2 = link|unlink_
    local -n map=LINKS_$1
    local k
    for k in "${!map[@]}"; do "$2" "$k" "${map[$k]}"; done
}

# ~/.config/hypr/local.lua: this machine's settings, written once, never overwritten
make_local_lua() {
    local dst=$CONFIG/hypr/local.lua kb nv=false apps=""
    if [[ -e $dst ]]; then skip "ok      $(tilde "$dst") (yours, untouched)"; return; fi
    kb=$(localectl status 2>/dev/null | awk -F': *' '/X11 Layout/ {print $2; exit}' || true)
    [[ $kb =~ ^[a-z,]+$ ]] || kb=us
    [[ $GPU == nvidia ]] && nv=true
    ((SEL[dolphin])) && apps+='\n        files    = "dolphin",'
    ((SEL[helium]))  && apps+='\n        browser  = "helium-browser",'
    step "create  $(tilde "$dst") (keyboard: $kb, nvidia: $nv)"
    ((DRY)) && return
    mkdir -p "$(dirname "$dst")"
    sed -e "s/^    kb_layout = \"us\",/    kb_layout = \"$kb\",/" \
        -e "s/^    nvidia = false,/    nvidia = $nv,/" \
        -e "s/^    apps = {\$/    apps = {$apps/" "$REPO/hypr/local.example.lua" > "$dst"
}

install_base() {
    links base link
    # an old hyprland.conf (Hyprland writes a default one on first start) could be picked
    # instead of hyprland.lua: set it aside
    [[ -e $CONFIG/hypr/hyprland.conf && ! -L $CONFIG/hypr/hyprland.conf ]] && backup "$CONFIG/hypr/hyprland.conf"
    make_local_lua
}

# turn on a system service if it isn't (only when packages are installed too)
enable_service() {
    ((PACKAGES)) && have systemctl || return 0
    systemctl is-enabled "$1" >/dev/null 2>&1 && { skip "ok      $1"; return 0; }
    step "enable  $1"
    run sudo systemctl enable --now "$1"
}

# NetworkManager: only turned on if nothing else manages the network (two managers fight)
install_network() {
    local other
    for other in systemd-networkd.service connman.service netctl.service; do
        if systemctl is-enabled "$other" >/dev/null 2>&1; then
            warn "$other is managing the network: NetworkManager left off (the network panel needs it)"
            return 0
        fi
    done
    enable_service NetworkManager.service
}

install_drivers() {
    if ((CHWD)) && ((CHWD_TODO)) && ((PACKAGES)); then
        step "sudo chwd -a (CachyOS hardware detection)"
        run sudo chwd -a
    else
        skip "ok      drivers"
    fi
}

GTK_FILES=("$CONFIG/gtk-3.0/gtk.css" "$CONFIG/gtk-3.0/settings.ini" "$CONFIG/gtk-4.0/gtk.css" "$CONFIG/gtk-4.0/settings.ini")
install_gtk() {
    local f
    for f in "${GTK_FILES[@]}"; do keep "$f"; done
    step "theme   $(tilde "$DATA/themes/MiShell")"
    run bash "$REPO/scripts/gtk-theme.sh" >/dev/null
}
install_icons() {
    if [[ -d $DATA/icons/YAMIS || -d /usr/share/icons/yet-another-monochrome-icon-set ]] || ((DRY)); then
        step "icons   $(tilde "$DATA/icons/YAMIS-Nothing")"
        run bash "$REPO/scripts/icon-theme.sh" >/dev/null
    else
        warn "YAMIS isn't installed: icons skipped (install yamis-icon-theme-git and run this again)"
    fi
}
uninstall_gtk() {
    local f
    for f in "${GTK_FILES[@]}"; do restore "$f"; done
    if [[ -d $DATA/themes/MiShell ]]; then step "remove  $(tilde "$DATA/themes/MiShell")"; run rm -rf "$DATA/themes/MiShell"; fi
}
uninstall_icons() {
    if [[ -d $DATA/icons/YAMIS-Nothing ]]; then step "remove  $(tilde "$DATA/icons/YAMIS-Nothing")"; run rm -rf "$DATA/icons/YAMIS-Nothing"; fi
}

install_fonts() {
    if font 'Doto'; then skip "ok      Doto"; return; fi
    step "fetch   Doto → $(tilde "$DATA/fonts/Doto.ttf")"
    ((DRY)) && return
    if curl -fsSL --create-dirs -o "$DATA/fonts/Doto.ttf" "$DOTO_URL"; then
        fc-cache -f "$DATA/fonts" >/dev/null 2>&1 || true
    else
        warn "could not download Doto; get it from https://fonts.google.com/specimen/Doto"
    fi
}

CLAUDE_SETTINGS=$HOME/.claude/settings.json
claude_hooks() { sed "s|@DOTFILES@|$REPO|g" "$REPO/claude/hooks.json"; }
install_hooks() {
    have jq || die "the hooks item needs jq"
    local cur='{}'
    [[ -f $CLAUDE_SETTINGS ]] && { jq -e . "$CLAUDE_SETTINGS" >/dev/null || die "$(tilde "$CLAUDE_SETTINGS") is not valid JSON"; cur=$(<"$CLAUDE_SETTINGS"); }
    keep "$CLAUDE_SETTINGS"
    step "merge   hooks → $(tilde "$CLAUDE_SETTINGS")"
    ((DRY)) && return
    mkdir -p "$(dirname "$CLAUDE_SETTINGS")"
    # per event: drop our entries if already there, then append them (idempotent, keeps your own hooks)
    jq --argjson h "$(claude_hooks)" '
        .hooks = reduce ($h.hooks | to_entries[]) as $e (.hooks // {};
            .[$e.key] = (((.[$e.key] // []) - $e.value) + $e.value))' <<<"$cur" > "$CLAUDE_SETTINGS.tmp"
    mv "$CLAUDE_SETTINGS.tmp" "$CLAUDE_SETTINGS"
}
uninstall_hooks() {
    [[ -f $CLAUDE_SETTINGS ]] || { skip "skip    $(tilde "$CLAUDE_SETTINGS") (none)"; return; }
    step "remove  hooks from $(tilde "$CLAUDE_SETTINGS")"
    ((DRY)) && return
    jq --argjson h "$(claude_hooks)" '
        .hooks = reduce ($h.hooks | to_entries[]) as $e (.hooks // {};
            .[$e.key] = ((.[$e.key] // []) - $e.value) | if .[$e.key] == [] then del(.[$e.key]) else . end)
        | if .hooks == {} then del(.hooks) else . end' "$CLAUDE_SETTINGS" > "$CLAUDE_SETTINGS.tmp"
    mv "$CLAUDE_SETTINGS.tmp" "$CLAUDE_SETTINGS"
}

install_ollama() { enable_service ollama.service; }

install_bt_session() {
    links btsession link
    if [[ $(loginctl show-user "$USER" -p Linger --value 2>/dev/null) != yes ]]; then
        step "enable  loginctl linger for $USER"
        run loginctl enable-linger "$USER"
    fi
    return 0
}

install_greeter() {
    local args=()
    ((YES)) && args+=(-y)
    step "sudo greeter/install.sh ${args[*]}"
    ((DRY)) && return
    sudo bash "$REPO/greeter/install.sh" "${args[@]}"
    ((SEL[bt-session])) && { step "sudo greeter/no-sound.sh"; sudo sh "$REPO/greeter/no-sound.sh"; }
    return 0
}

GLYPHCAST_GIT=https://github.com/quietcoil/glyphcast
install_glyphcast() {
    if ! have cargo; then
        ((PACKAGES)) || { warn "glyphcast needs Rust (cargo): skipped"; return 0; }
        step "sudo pacman -S rust"
        run sudo pacman -S --needed --noconfirm rust || { warn "could not install Rust: no ASCII wallpaper"; return 0; }
    fi
    # rustup without a toolchain yet
    if have rustup && ! rustup default >/dev/null 2>&1; then step "rustup default stable"; run rustup default stable; fi
    step "build   glyphcast → $(tilde "$HOME/.local/bin/glyphcast")"
    ((DRY)) && return
    local log
    if ! log=$(cargo install --locked --git "$GLYPHCAST_GIT" --root "$HOME/.local" glyphcast 2>&1); then
        printf '%s\n' "$log" | tail -n 5 >&2
        warn "could not build glyphcast: the plain wallpaper is used"
    elif [[ $log == *Replac* ]] && have qs; then
        # updated: the daemon still running is the old one; mi-shell starts the new one
        qs -c mi-shell ipc call wallpaper restart >/dev/null 2>&1 || true
    fi
    return 0
}

configure() {   # $1 = item
    case $1 in
        base)      install_base ;;
        kitty)     links kitty link ;;
        fonts)     install_fonts ;;
        fontconfig) links fontconfig link ;;
        idle)      links idle link ;;
        gaming)    links gaming link; enable_service power-profiles-daemon.service ;;
        network)   install_network ;;
        gtk)       install_gtk ;;
        icons)     install_icons ;;
        ollama)    if ((PACKAGES)); then install_ollama; fi ;;
        drivers)   install_drivers ;;
        bluetooth) enable_service bluetooth.service ;;
        hooks)     install_hooks ;;
        bt-session) install_bt_session ;;
        greeter)   install_greeter ;;
        ascii)     install_glyphcast ;;
        helium)    step "theme   helium/eva-nothing-theme (load it once: chrome://extensions → Load unpacked)"
                   ((DRY)) || python3 -I "$REPO/scripts/helium-theme.py" --force >/dev/null || warn "could not make the Helium theme" ;;
        vesktop)   step "theme   ~/.config/vesktop/themes/mi-shell.theme.css (on in Vencord → Themes)"
                   ((DRY)) || python3 -I "$REPO/scripts/vesktop-theme.py" --force --enable || warn "could not make the Vesktop theme" ;;
        *)         skip "nothing to configure" ;;
    esac
}
unconfigure() {
    case $1 in
        base)      links base unlink_; restore "$CONFIG/hypr/hyprland.conf"
                   skip "kept    $(tilde "$CONFIG/hypr/local.lua") (your settings)" ;;
        kitty)     links kitty unlink_ ;;
        fonts)     skip "kept    fonts" ;;
        fontconfig) links fontconfig unlink_ ;;
        idle)      links idle unlink_ ;;
        gaming)    links gaming unlink_ ;;
        gtk)       uninstall_gtk ;;
        icons)     uninstall_icons ;;
        hooks)     uninstall_hooks ;;
        bt-session) links btsession unlink_ ;;
        greeter)   step "sudo greeter/install.sh --uninstall"; ((DRY)) || sudo bash "$REPO/greeter/install.sh" --uninstall ;;
        ascii)     if [[ -x $HOME/.local/bin/glyphcast ]]; then
                       step "remove  $(tilde "$HOME/.local/bin/glyphcast")"; run cargo uninstall --root "$HOME/.local" glyphcast
                   fi ;;
        *)         return 0 ;;
    esac
}
CONFIG_ITEMS=" base drivers bluetooth kitty fonts fontconfig gtk icons idle network gaming ascii ollama hooks bt-session greeter helium vesktop "

# ── uninstall ─────────────────────────────────────────────────────────────────
if ((UNINSTALL)); then
    # default: everything this script can undo, minus the login screen unless asked for
    if [[ $MODE != list ]]; then for id in "${IDS[@]}"; do SEL[$id]=1; done; SEL[greeter]=0; fi
    ((DRY)) && printf '%sdry run: nothing will change%s\n' "$Y" "$N"
    for id in "${IDS[@]}"; do
        ((SEL[$id])) && [[ $CONFIG_ITEMS == *" $id "* && ! " ollama drivers bluetooth network " == *" $id "* ]] || continue
        say "Removing: ${TITLE[$id]}"
        unconfigure "$id"
    done
    say "Done. Packages were kept (remove them with pacman -Rns if you want)."
    exit 0
fi

# ── plan ──────────────────────────────────────────────────────────────────────
if [[ $MODE == interactive ]]; then tui; SEL[base]=1; fi
((SEL[base])) || [[ -L $CONFIG/quickshell/mi-shell ]] || warn "Desktop not selected: the other items assume the shell and Hyprland config are installed"
((ARCH_LIKE)) || { ((PACKAGES)) && warn "not an Arch-based system: packages skipped, install them by hand (./install.sh --list)"; PACKAGES=0; }
((PACKAGES)) && plan_packages

# AUR items need paru
if ((PACKAGES)) && ((${#AUR_PKGS[@]})) && ! ((SEL[paru])) && ! have paru; then
    warn "AUR packages selected without paru: they will be skipped (${AUR_PKGS[*]})"
fi

echo
say "Plan"
printf '    %s%s · %s%s\n' "$DIM" "$OS_NAME" "$GPU_NAME" "$N"
for id in "${IDS[@]}"; do ((SEL[$id])) && printf '    %s%s%s %s\n' "$A" "$ON" "$N" "${TITLE[$id]}"; done
if ((PACKAGES)); then
    if ((${#REPO_PKGS[@]})); then
        printf '\n    %srepos (%d):%s %s\n' "$B" "${#REPO_PKGS[@]}" "$N" "$(fold -s -w 80 <<<"${REPO_PKGS[*]}" | sed '2,$s/^/                /')"
        printf '    %s(pacman -Syu: updates the rest of the system too, as Arch requires)%s\n' "$DIM" "$N"
    fi
    ((${#AUR_PKGS[@]})) && printf '    %sAUR (%d):%s %s\n' "$B" "${#AUR_PKGS[@]}" "$N" "${AUR_PKGS[*]}"
    ((SEL[paru])) && ! have paru && [[ -z ${INREPO[paru]:-} ]] && printf '    %sparu:%s built from the AUR (paru-bin)\n' "$B" "$N"
    ((${#REPO_PKGS[@]} + ${#AUR_PKGS[@]})) || printf '\n    %spackages: all installed already%s\n' "$DIM" "$N"
else
    printf '\n    %spackages: skipped (--no-packages)%s\n' "$DIM" "$N"
fi
if [[ -n $HYPR_VER && $(printf '%s\n' 0.55.0 "$HYPR_VER" | sort -V | head -n1) != 0.55.0 ]]; then
    warn "Hyprland $HYPR_VER is installed; mi-shell needs 0.55+ (it will be updated with -Syu)"
fi
echo

if ((DRY)); then
    printf '%sdry run: nothing will change%s\n' "$Y" "$N"
elif ! ((YES)); then
    read -rp "    Install? [Y/n] " r
    [[ -z $r || $r == [yY]* ]] || { echo "Cancelled. Nothing was changed."; exit 1; }
fi

# ── do it ─────────────────────────────────────────────────────────────────────
# ask for the password once, up front, only if something needs root
needs_sudo() {
    ((PACKAGES)) || return 1
    ((${#REPO_PKGS[@]} + ${#AUR_PKGS[@]})) && return 0
    ((SEL[paru])) && ! have paru && return 0
    ((SEL[greeter])) && return 0
    ((SEL[drivers])) && ((CHWD_TODO)) && return 0
    local svc
    for svc in bluetooth:bluetooth.service ollama:ollama.service network:NetworkManager.service; do
        ((SEL[${svc%%:*}])) && ! systemctl is-enabled "${svc#*:}" >/dev/null 2>&1 && return 0
    done
    return 1
}
REBOOT=0 FAILED=()
if ! ((DRY)) && needs_sudo; then sudo_keepalive; fi
if ((PACKAGES)) && ! ((DRY)); then install_packages; fi

# each item in its own subshell with errexit: one that fails is reported and the rest go on
for id in "${IDS[@]}"; do
    ((SEL[$id])) && [[ $CONFIG_ITEMS == *" $id "* ]] || continue
    say "${TITLE[$id]}"
    set +e
    ( set -e; configure "$id" )
    rc=$?
    set -e
    ((rc == 0)) || { warn "${TITLE[$id]} failed (exit $rc): the rest was installed. Run ./install.sh again to retry"; FAILED+=("${TITLE[$id]}"); }
done

((DRY)) && exit 0
echo
if ((${#FAILED[@]})); then
    say "Done, except: $(IFS=,; echo "${FAILED[*]}" | sed 's/,/, /g')"
    echo "    Fix what the messages above say and run ./install.sh again: it only redoes what's missing."
else
    say "Done."
fi
if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
    echo "    Hyprland reloads by itself; (re)start the shell with:  qs -c mi-shell kill; qs -c mi-shell -d"
elif ((SEL[greeter])) || [[ -n $DM ]]; then
    echo "    Log out (or reboot) and choose Hyprland on the login screen."
else
    echo "    There's no login screen: log in on the text console and type  start-hyprland"
    echo "    (or run ./install.sh --only greeter for mi-shell's login screen)."
fi
echo "    Then: Super+I to pick a wallpaper and accent · Super+H for every shortcut"
echo "    Wallpapers go in ~/Pictures/Wallpapers (none are included)."
echo "    This machine's monitors, keyboard and apps: $(tilde "$CONFIG/hypr/local.lua")"
((SEL[drivers])) && ((CHWD_TODO)) && ((PACKAGES)) && REBOOT=1
((SEL[drivers])) && ((${#REPO_PKGS[@]})) && [[ " ${REPO_PKGS[*]} " =~ \ (nvidia|mesa|vulkan|intel-ucode|amd-ucode) ]] && REBOOT=1
((REBOOT)) && printf '    %sReboot to load the new drivers.%s\n' "$Y" "$N"
((SEL[ollama])) && echo "    Local AI: ollama pull qwen2.5:7b"
((SEL[claude])) && echo "    Claude chat: run  claude  once in a terminal to log in"
exit 0
