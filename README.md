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

`Super+W` turns the wallpaper into colored ASCII art. It "prints" itself line by line, following
the shapes of the image like a 3D printer. The ASCII version and its print order are generated
automatically the first time you pick a wallpaper.

<div align="center">
<img src="docs/ascii.gif" alt="the wallpaper printing itself as ASCII art" width="100%">
</div>

## ✦ Features

| | |
|---|---|
| **Bar** | workspaces, active window, clock, weather, now playing with a live audio spectrum (cava), Bluetooth, CPU/GPU/RAM, updates, toggles |
| **Launcher** `Super+R` | apps (fuzzy, also by initials: `vsc`), with one-character modes: `=` calculator and unit/currency conversion · `>` run · `?` web · `/` files · `:` emoji · `#` clipboard |
| **AI chat** `Super+A` | quick questions to Claude or to a local model through Ollama |
| **Notes** `Super+N` | Markdown vault, one `.md` per note, plus clipboard history |
| **Overview** `Super+Tab` | live windows from every workspace: drag them or press 1–9 to move them |
| **Dev workspace** `Super+D` | sidebar with your projects: open Claude Code, a terminal or VS Code in each one |
| **Control center** `Super+Esc` | audio, Bluetooth, network/VPN, notification history and do-not-disturb, system |
| **Lock + login** | own lock screen and a twin greetd login screen with the same look |
| **Live theming** `Super+I` | accent color, wallpaper, dock apps, night light. Changes apply and save instantly |
| **Extras** | game mode, screen recording (NVENC), OCR from a screen region, color picker, Claude Code agent notifications |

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

Full design notes (Spanish): [`quickshell/mi-shell/DISEÑO.md`](quickshell/mi-shell/DISEÑO.md)

## ✦ Install

> [!NOTE]
> These are my personal dotfiles, built for my machine (CachyOS, one 1080p monitor, NVIDIA).
> Expect to adjust paths and apps. Comments in the code are in Spanish.

**Requirements:** Hyprland (Lua config), Quickshell, kitty, `cliphist` + `wl-clip-persist`, `hypridle`, the Doto and JetBrains Mono Nerd fonts, Python 3 (for the ASCII wallpapers).

```sh
git clone https://github.com/quietcoil/dotfiles ~/Projects/dotfiles
cd ~/Projects/dotfiles

ln -s "$PWD/quickshell/mi-shell" ~/.config/quickshell/mi-shell
ln -s "$PWD/hypr/hyprland.lua"   ~/.config/hypr/hyprland.lua
ln -s "$PWD/kitty/kitty.conf"    ~/.config/kitty/kitty.conf

qs -c mi-shell        # or let Hyprland start it
```

Add your own wallpapers to `wallpapers/` or `~/Pictures/Wallpapers` (images aren't included),
then pick one with `Super+I`.

**Optional:** `satty` (draw on screenshots) · `tesseract` (OCR) · `fd` (file search) · `wf-recorder` (recording) ·
`hyprsunset` (night light) · `pacman-contrib` (updates) · `libqalculate` (calculator) · `cava` (spectrum) · `ollama` (local AI)

## ✦ Repository

| Path | What |
|---|---|
| [`quickshell/mi-shell/`](quickshell/mi-shell) | the shell: `modules/` (UI), `services/` (audio, media, notifications, weather, VPN…), `shaders/` |
| [`hypr/`](hypr) | Hyprland config (Lua) and hypridle |
| [`greeter/`](greeter) | login screen (greetd + Quickshell): `sudo bash greeter/instalar.sh` |
| [`kitty/`](kitty) · [`gtk/`](gtk) · [`fontconfig/`](fontconfig) | terminal, GTK theme and fonts in the same palette |
| [`claude/`](claude) | Claude Code hooks for the agent notifications |
| [`scripts/`](scripts) | GTK/icon theme generators, screenshots, force-quit, Widevine for Helium |
| [`wallpapers/tools/`](wallpapers/tools) | ASCII wallpaper generator and print-order maps |

## ✦ Credits

[Quickshell](https://quickshell.outfoxxed.me/) · [Hyprland](https://hyprland.org/) · [Doto](https://fonts.google.com/specimen/Doto) ·
[JetBrains Mono](https://www.jetbrains.com/lp/mono/) · YAMIS icons.
Wallpaper in the screenshots: [「エメラルドに沈み込んで」](https://www.pixiv.net/en/artworks/79989985) by [三日](https://www.pixiv.net/en/users/6898512) on pixiv. Not included in this repo; all rights belong to the artist.

<div align="center"><sub>made by <a href="https://github.com/quietcoil">quietcoil</a></sub></div>
