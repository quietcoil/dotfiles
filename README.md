<div align="center">

# mi-shell

**A desktop shell for Hyprland, written from scratch in QML with [Quickshell](https://quickshell.outfoxxed.me/).**

EVA-01 × Nothing × brutalism: dot-matrix type, square corners, dark glass, one accent color.

![Hyprland](https://img.shields.io/badge/Hyprland-0.57-58E1FF?style=flat-square&logo=hyprland&logoColor=white)
![Quickshell](https://img.shields.io/badge/Quickshell-QML-41CD52?style=flat-square&logo=qt&logoColor=white)
![CachyOS](https://img.shields.io/badge/CachyOS-Arch-1793D1?style=flat-square&logo=archlinux&logoColor=white)
![Wayland](https://img.shields.io/badge/Wayland-only-FFBC00?style=flat-square&logo=wayland&logoColor=black)
![License](https://img.shields.io/badge/license-MIT-lightgrey?style=flat-square)

<img src="docs/hero.jpg" alt="mi-shell: bar and app launcher" width="100%">

<sub><i>Español: <a href="README.es.md">README.es.md</a></i></sub>

</div>

## ✦ ASCII wallpaper

`Super+W` turns the wallpaper into colored ASCII art. It "prints" itself like a 3D printer: the
outlines first, then the fill growing out from them, with a nozzle in your accent color. The
wallpaper is drawn by [glyphcast](https://github.com/quietcoil/glyphcast), its own program, at
each monitor's resolution. Nothing to generate: pick a wallpaper and it's ready.

<div align="center">
<img src="docs/ascii.gif" alt="the wallpaper printing itself as ASCII art" width="100%">
</div>

## ✦ Features

| | |
|---|---|
| **Bar** | workspaces, active window, clock, weather, now playing with a live audio spectrum (cava), Bluetooth headphones with their battery, CPU/GPU/RAM, updates, toggles |
| **Launcher** `Super+R` | apps (fuzzy, also by initials: `vsc`), with one-character modes: `=` calculator and unit/currency conversion · `>` run · `?` web · `/` files · `:` emoji · `#` clipboard |
| **AI chat** `Super+A` | quick questions to Claude or to a local model through Ollama |
| **Notes** `Super+N` | Markdown vault, one `.md` per note, plus clipboard history |
| **Overview** `Super+Tab` | live windows from every workspace: drag them or press 1–9 to move them |
| **Dev workspace** `Super+D` | sidebar with your projects: open Claude Code, a terminal or VS Code in each one |
| **Control center** `Super+Esc` | audio, Bluetooth, network/VPN, notification history and do-not-disturb, system |
| **Lock + login** | own lock screen and a twin greetd login screen with the same look |
| **Live theming** `Super+I` | accent color, wallpaper, dock apps, night light. Changes apply and save instantly |
| **Extras** | game mode, screen recording (NVENC on NVIDIA), OCR from a screen region, color picker, Claude Code agent notifications |

Everything opens with a shortcut **and** with a click. `Super+H` shows the cheat sheet.

<table>
  <tr>
    <td width="40%"><img src="docs/settings.jpg" alt="settings panel"></td>
    <td><img src="docs/keys.jpg" alt="keyboard cheat sheet"></td>
  </tr>
  <tr>
    <td align="center"><sub>Settings: accent, wallpaper, dock, bar</sub></td>
    <td align="center"><sub>Cheat sheet (<code>Super+H</code>)</sub></td>
  </tr>
</table>

## ✦ Design

| | |
|---|---|
| **Shape** | 0 px corners, visible 1–2 px borders, no shadows or gradients |
| **Surfaces** | dark glass (translucent + Hyprland blur) with solid inner blocks |
| **Type** | [Doto](https://fonts.google.com/specimen/Doto) (dot matrix) for big numbers and titles · JetBrains Mono Nerd Font for everything else |
| **Color** | black and greys, one accent for what's active (EVA red `#d71921` by default) and EVA green `#7fb03a` for OK |
| **Motion** | short transitions only (≤ 150 ms), no bounces |
| **Details** | UPPERCASE labels and HUD/terminal touches: `[ 01 ]`, `//`, `>_` |

Full design notes: [`quickshell/mi-shell/DESIGN.md`](quickshell/mi-shell/DESIGN.md)

## ✦ Install

> [!NOTE]
> This is my own desktop, built for me and shared in case you want the same. It's made for
> **CachyOS / Arch** with Hyprland 0.55+ (Lua config).

On a fresh CachyOS install (any edition, even with no desktop) or Arch, from a terminal or a TTY:

```sh
sudo pacman -S --needed git
git clone https://github.com/quietcoil/dotfiles ~/dotfiles
~/dotfiles/install.sh
```

You get a checklist. Pick what you want, read what each item does, press Enter, check the plan, confirm:

```
 MI-SHELL // INSTALLER                                          [ 01 ] SELECT
 CachyOS · GeForce RTX 2070 · paru ✓ · Hyprland 0.57.2
 ────────────────────────────────────────────────────────────────────────────
  // BASE
   [■] Desktop                      required
   [■] AUR helper (paru)            installed
  // LOOK
 > [■] Fonts
   [■] Icons                        AUR
  // FEATURES
   [■] Audio spectrum
   [ ] Screen recording
 ────────────────────────────────────────────────────────────────────────────
  Inter for the interface, Doto (dot-matrix clock and titles) and font defaults.
  packages: inter-font

  ↑↓ move  space select  d defaults  a all  n none  enter continue  q quit
```

Then log out and choose **Hyprland** on the login screen. On a system without one (a minimal install
that boots to the text console), mi-shell's login screen is preselected; leave it out and you log in on
the console and type `start-hyprland`.
`Super+I` to pick a wallpaper and accent color, `Super+H` for every shortcut.

**What it does**

- **Packages**: official repos through `pacman -Syu` (a full update, as Arch requires), AUR through
  [paru](https://github.com/Morganamilo/paru). CachyOS ships paru; on plain Arch it's built first.
- **Hardware is detected, not assumed**, and preselects the hardware items:
  - **Graphics drivers**: on CachyOS, its own detector (`chwd`) installs the right driver, as the CachyOS installer
    does. On Arch: Mesa + Vulkan for Intel / AMD, the open NVIDIA driver (DKMS, with headers for your kernels)
    for Turing and newer, and the CPU microcode. Hybrid laptops get both. Older NVIDIA cards are pointed to the wiki.
  - **Bluetooth** and **Laptop** (battery in the bar, brightness keys) are only preselected if that hardware
    exists, so you don't get packages you won't use.
  - NVIDIA settings in `local.lua` only on NVIDIA; the local AI build matches the GPU (`ollama-cuda` / `-rocm`).
- Works in a terminal or a bare TTY (plain-text checklist there).
- **Configs are symlinked** from the clone into `~/.config`, so keep the clone where it is.
  **Nothing is deleted**: any file in the way is moved to `<file>.mi-shell.bak`.
- **Asks for your password once** (for pacman and services). Running it again only does what's missing.
- Writes `~/.config/hypr/local.lua` with your keyboard layout, GPU and chosen apps.

**Without the checklist:** `./install.sh --yes` installs the defaults, `--with`/`--without`/`--only a,b`
change the selection, `--no-packages` only links configs, `--dry-run` shows the plan and changes nothing.
`./install.sh --list` shows every item with its packages.

### What you can install

■ = selected by default. Everything except **Desktop** is optional, and what you leave out isn't installed
or configured: the shell hides or explains what's missing, and the theme, icons and cursor are only applied if installed.

| | Item | What for | Packages |
|---|---|---|---|
| **Base** | Desktop (required) | Hyprland + Quickshell: bar, dock, launcher, notifications, control center, lock screen, overview, media keys, audio. kitty too: the shell opens it for updates, projects and commands | `hyprland` `quickshell` `kitty` `pipewire` … 18 in all (`--list`) |
| | AUR helper ■ | installs the AUR items below | `paru` |
| **Hardware** | Graphics drivers ■ | right driver for each GPU + CPU microcode (CachyOS: `chwd`) | detected: `mesa` `vulkan-intel` / `vulkan-radeon` / `nvidia-open-dkms` … |
| | Bluetooth ■ if found | Bluetooth service + control center section | `bluez` `bluez-utils` |
| | Laptop ■ if found | battery in the bar, brightness keys with the on-screen bar | `brightnessctl` `upower` |
| **Look** | Terminal theme ■ · GTK theme ■ | kitty and GTK 3/4 apps in the same palette | — |
| | Fonts ■ · Font defaults ■ | Doto + Inter · make them the system-wide defaults (leave off to keep yours) | `inter-font` |
| | Cursor ■ · Icons ■ | Simp1e cursor · YAMIS icons recolored to the palette | AUR: `xcursor-simp1e-adw-dark` `yamis-icon-theme-git` |
| **Features** | Screenshots ■ · Clipboard history ■ | `Print` / `Super+Shift+S` · `#` in the launcher, with images | `grim` `slurp` · `cliphist` `wl-clip-persist` |
| | Auto lock ■ · Network panel ■ | lock after 10 min, screen off after 15 · Wi-Fi and VPN in the control center | `hypridle` · `networkmanager` |
| | ASCII wallpapers ■ · System monitor ■ | `Super+W` · click on the sensors (yours if you have one, else btop) | [glyphcast](https://github.com/quietcoil/glyphcast) (built with Rust) · `btop` |
| | Audio spectrum ■ · Night light ■ | live spectrum next to the song · warmer screen at night | `cava` · `hyprsunset` |
| | Annotate ■ · OCR ■ · Color picker ■ | `Super+Shift+E` · `T` · `P` | `satty` · `tesseract` · `hyprpicker` |
| | Launcher extras ■ · Screen recording ■ | file search and calculator · `Super+Shift+R` with desktop audio | `fd` `libqalculate` · `wf-recorder` |
| | Update count ■ · Audio extras ■ | pending updates in the bar · mixer and notification sounds | `pacman-contrib` · `pavucontrol` `sound-theme-freedesktop` |
| | Gaming | game mode also sets the CPU to full speed · MangoHud caps games at 60 FPS so voice and a Discord stream don't stutter (`mangohud %command%` in Steam) | `power-profiles-daemon` `mangohud` |
| **AI** | Claude chat | `Super+A` with Claude (needs an account) | `claude-code` |
| | Local AI chat | a local model in the same chat | `ollama-cuda` / `ollama-rocm` / `ollama` |
| | Claude Code notifications | one card per agent: done / needs you, jump to its window | — |
| **System** | Login screen ■ if none | replaces SDDM / Plasma Login with mi-shell's (asks first, can be undone); preselected when there's no login screen | `greetd` |
| | Keep Bluetooth on logout | headphones stay connected across sessions | — |
| **My apps** | Dolphin · Helium · Spotify · Vesktop | what I use; set as `Super+E` / `Super+B`. Helium and Vesktop (Discord) get a theme in the shell's look | `dolphin` `helium-browser-bin` `spotify-launcher` `vesktop-bin` |

## ✦ Configuration

| What | Where |
|---|---|
| Monitors, keyboard layout, NVIDIA, default apps, extra binds | `~/.config/hypr/local.lua` (template: [`hypr/local.example.lua`](hypr/local.example.lua)). Not tracked, survives updates |
| Accent color, wallpaper, dock apps, weather city, night light | `Super+I`. Saved instantly |
| Projects folder, notes vault, AI models, thresholds | [`quickshell/mi-shell/Config.qml`](quickshell/mi-shell/Config.qml) |
| Wallpapers | `~/.local/share/wallpapers`, `~/Pictures/Wallpapers` or `wallpapers/` in the repo (images aren't included) |
| Screenshots · recordings · notes | `~/Pictures/Screenshots` · `~/Videos/Recordings` · `~/Documents/Notes` (one `.md` per note, Obsidian-compatible) |

## ✦ Keybindings

| Keys | Action |
|---|---|
| `Super+Return` · `Super+E` · `Super+B` | terminal · file manager · browser (set them in `local.lua`) |
| `Super+R` | launcher: apps, `=` calculator, `>` run, `?` web, `/` files, `:` emoji, `#` clipboard |
| `Super+A` · `Super+N` | AI chat · notes + clipboard history |
| `Super+Tab` | overview of every workspace (drag windows, or press 1–9 to move them) |
| `Super+D` · `Super+Shift+D` | dev workspace with the projects sidebar · send window there |
| `Super+Esc` · `Super+I` · `Super+H` | control center · settings · cheat sheet |
| `Super+L` · `Super+W` | lock · switch wallpaper to ASCII and back |
| `Print` · `Super+Shift+S` · `Super+Shift+E` | screenshot: full · region · region + annotate |
| `Super+Shift+T` · `Super+Shift+P` | copy text from a region (OCR) · color picker |
| `Super+Shift+R` · `Super+Shift+G` | record screen (again = stop) · game mode (CPU at full speed) |
| Volume · media · brightness keys | with an on-screen bar (brightness on laptops) |
| `Super+C` · `Super+Shift+C` | close window · kill the app (SIGTERM, then SIGKILL) |
| `Super+V` · `F` · `M` · `J` · `P` | float · fullscreen · maximize · toggle split · pseudotile |
| `Super+G` · `Super+,` · `Super+.` | group windows into tabs · previous · next tab |
| `Super+←↑→↓` · `Super+1…9` (+`Shift`) | focus · workspace (move the window there) |

Scripting: `qs -c mi-shell ipc call toggle dnd|caffeine|night|mic|game` and `qs -c mi-shell ipc call ui <panel>`.

## ✦ Updating and uninstalling

```sh
cd ~/dotfiles && git pull    # Hyprland and the shell reload by themselves
./install.sh                 # only needed to add items or packages
./install.sh --only ascii    # update glyphcast (the wallpaper) to its latest version

./install.sh --uninstall     # remove the links and restore your .mi-shell.bak files
```

`--uninstall` keeps the packages (remove them with `pacman -Rns` if you want), `local.lua` and the fonts.
The login screen is only undone with `--uninstall --only greeter`.

## ✦ Troubleshooting

- **Nothing shows up / the bar is missing**: run `qs -c mi-shell` in a terminal and read the error.
  If `~/.config/quickshell/shell.qml` exists, Quickshell ignores named configs: move it away.
- **Wrong resolution or keyboard layout**: edit `~/.config/hypr/local.lua` (`hyprctl monitors` lists names and modes).
  A mistake there is logged and the file is skipped, so the desktop still starts.
- **Invisible cursor or broken video decoding on NVIDIA**: set `nvidia = true` in `local.lua`.
- **Check the Hyprland config without applying it**: `Hyprland --verify-config -c ~/.config/hypr/hyprland.lua`
- **Login screen doesn't appear**: `Ctrl+Alt+F3`, log in, run `start-hyprland`. Go back with `sudo greeter/install.sh --uninstall`.

## ✦ Repository

| Path | What |
|---|---|
| [`quickshell/mi-shell/`](quickshell/mi-shell) | the shell: `modules/` (UI), `services/` (audio, media, notifications, weather, VPN…) |
| [`install.sh`](install.sh) | the installer (`--help`) |
| [`hypr/`](hypr) | Hyprland config (Lua), hypridle, and the `local.lua` template |
| [`greeter/`](greeter) | login screen (greetd + Quickshell): `./install.sh --with greeter` |
| [`kitty/`](kitty) · [`gtk/`](gtk) · [`fontconfig/`](fontconfig) | terminal, GTK theme and fonts in the same palette |
| [`claude/`](claude) | Claude Code hooks for the agent notifications (`--with hooks`) |
| [`mangohud/`](mangohud) | MangoHud: 60 FPS cap (`Shift_L+F1` = no cap), overlay hidden (`Shift_R+F12`) |
| [`vesktop/`](vesktop) | Vesktop (Discord) theme: the shell's palette, square shapes, mono type, HUD labels |
| [`scripts/`](scripts) | GTK/icon theme generators, the Helium and Vesktop themes (follow your accent and wallpaper), screenshots, force-quit, Widevine for Helium |

## ✦ Credits

[Quickshell](https://quickshell.outfoxxed.me/) · [Hyprland](https://hyprland.org/) · [Doto](https://fonts.google.com/specimen/Doto) ·
[JetBrains Mono](https://www.jetbrains.com/lp/mono/) · YAMIS icons.
Wallpaper in the screenshots: [「エメラルドに沈み込んで」](https://www.pixiv.net/en/artworks/79989985) by [三日](https://www.pixiv.net/en/users/6898512) on pixiv. Not included in this repo; all rights belong to the artist.

<div align="center"><sub>made by <a href="https://github.com/quietcoil">quietcoil</a></sub></div>
