# dotfiles · mi-shell

My Linux desktop: **CachyOS + Hyprland + mi-shell**, a desktop shell I wrote from scratch in
[Quickshell](https://quickshell.outfoxxed.me/) (QML).

> Simple, good-looking, comfortable for daily use. Retro + modern with a cyberpunk touch —
> **EVA-01 × Nothing × brutalism**. *(Español: [README.es.md](README.es.md))*

<!-- TODO: screenshot / GIF here -->
<!-- ![mi-shell](docs/screenshot.png) -->

## What's in the shell

- **Bar + dock** — workspaces, now playing with a live audio spectrum (cava), tray, clock, updates.
- **Launcher** (`Super+R`) — apps (fuzzy, also by initials), calculator & unit/currency conversion,
  run commands, web search, files, emoji and clipboard history, each behind a one-char prefix.
- **AI chat panel** (`Super+A`) — Claude or a local model through Ollama.
- **Notes + clipboard** (`Super+N`) — Markdown vault, one `.md` per note.
- **Overview** (`Super+Tab`) — live windows from every workspace; drag or press 1–9 to move them.
- **Dev workspace** (`Super+D`) — sidebar with my projects: open Claude Code / terminal / VS Code per project.
- **Control center** — audio, Bluetooth, network/VPN, notification history + do-not-disturb, system.
- **Lock screen + login greeter** (greetd) — twins, same look.
- **Live theming** — pick a wallpaper and the accent color follows across the shell and kitty.
- **ASCII wallpaper mode** (`Super+W`) — the wallpaper "prints" itself line by line like a 3D printer.
- **Game mode**, screen recording (NVENC), OCR from a screen region, color picker, night light.
- **Claude Code agent notifications** — one live card per agent (✓ DONE / ● NEEDS YOU) with a jump-to-window button.

Everything opens with a shortcut *and* a click. `Super+H` shows the full cheat sheet.

## Design

| | |
|---|---|
| Corners | 0 px, 1–2 px visible borders, no shadows or gradients |
| Surfaces | dark glass (translucent + Hyprland blur), solid inner blocks |
| Type | **Doto** (dot matrix) for big numbers · **JetBrains Mono Nerd Font** for everything else |
| Color | black and grey; one red accent `#d71921` for active/important, EVA green `#7fb03a` for OK |
| Motion | short transitions only (≤150 ms), no bounces |

Full design notes (Spanish): [`quickshell/mi-shell/DISEÑO.md`](quickshell/mi-shell/DISEÑO.md).

## Layout

| Path | What |
|---|---|
| `quickshell/mi-shell/` | the shell — `modules/` (UI), `services/` (audio, media, notifications, weather, VPN…), `shaders/` |
| `hypr/` | Hyprland config (Lua) and hypridle |
| `greeter/` | login screen (greetd + Quickshell) — `sudo bash greeter/instalar.sh` |
| `kitty/`, `gtk/`, `fontconfig/` | terminal, GTK theme and fonts in the same palette |
| `claude/` | Claude Code hooks for the agent notifications |
| `scripts/` | GTK/icon theme generators, screenshots, force-quit, KDE removal, Widevine for Helium |
| `wallpapers/tools/` | ASCII wallpaper generator + "print order" maps. Drop your own images in `wallpapers/` (not tracked); the ASCII version is made when you pick one |

## Running it

```sh
ln -s "$PWD/quickshell/mi-shell" ~/.config/quickshell/mi-shell
qs -c mi-shell
```

Optional: `satty`, `tesseract`, `fd`, `wf-recorder`, `hyprsunset`, `pacman-contrib`, `libqalculate`,
`cava`, `ollama`. These are personal configs built for my machine, so expect to tweak paths and apps.
