# Changelog

## Unreleased

- The wallpaper is drawn by [glyphcast](https://github.com/quietcoil/glyphcast), a separate Rust
  program (`ascii` item: built into `~/.local/bin`). The ASCII art follows the image's contours
  with line glyphs, is made at each monitor's resolution and needs no pre-generated files; the
  print traces each line and jumps to the nearest next one. Replaces `Wallpaper.qml`'s shader and the
  Python tools (`wallpapers/tools/`, `shaders/print.frag`, python-numpy/pillow no longer needed)
- The nozzle follows the accent color; the lock screen's ASCII background is made with `glyphcast render`
- Bar: battery of the Bluetooth headphones next to the volume
- Vesktop (Discord) theme in the shell's look (`vesktop` item): black and the shell's grays,
  square corners with 1 px borders instead of shadows, JetBrains Mono, `// CATEGORY` labels, the
  accent only for what's active (open channel, mentions, unread badges, primary buttons, focus),
  destructive buttons outlined in red, and the ASCII wallpaper dimmed behind the title bar and
  server rail. `scripts/vesktop-theme.py` builds it from `vesktop/mi-shell.css`; mi-shell runs it
  when the accent or wallpaper changes and Vesktop picks it up at once

- Game mode also puts the CPU on the `performance` power profile (power-profiles-daemon) and puts
  the previous one back when it ends, so the game, voice chat and a Discord stream don't fight
  over a slow CPU
- `gaming` item: MangoHud config (`mangohud/MangoHud.conf`) with a 60 FPS cap, `Shift_L+F1` for no
  cap, and the overlay hidden (`Shift_R+F12`). Turn it on per game with `mangohud %command%`

## 1.0.0 — 2026-12-12

First public release.

- `install.sh`: guided installer for a fresh CachyOS / Arch desktop. A checklist screen to pick what
  to install, with a description of each item and what's required; then the plan and a confirmation
- Installs the packages: official repos with `pacman -Syu`, AUR with paru (built first on plain Arch).
  Hardware is detected: NVIDIA settings only on NVIDIA, the Ollama build that matches the GPU
- Configs are symlinked with automatic backups (`*.mi-shell.bak`); `--dry-run`, `--yes`, `--uninstall`,
  `--only` / `--with` / `--without`, `--no-packages`, `--list`
- Per-machine settings moved out of the repo into `~/.config/hypr/local.lua` (monitors, keyboard
  layout, NVIDIA, default apps, extra binds). Template: `hypr/local.example.lua`
- Hyprland config finds the repo by itself: the clone can live anywhere
- Login screen installer: works with any previous display manager, asks before switching,
  downloads Doto if needed, optional wallpaper, and `--uninstall` to go back
- Claude Code hooks ship as `claude/hooks.json`, merged into your settings instead of replacing them
- CI: shellcheck, JSON and Lua syntax, and an install/uninstall round trip
- Hardware detection: graphics drivers (CachyOS `chwd`; on Arch Mesa/Vulkan, open NVIDIA driver with
  DKMS headers, CPU microcode), Bluetooth and Laptop items preselected only when that hardware exists
- Laptops: battery in the bar (warning at 10 %), brightness keys with the on-screen bar
- Control center hides the Bluetooth section when there's no adapter
- Plain-text checklist on the Linux console (TTY)
- Fully modular: Desktop is a minimal core; screenshots, clipboard history, auto lock, network panel,
  ASCII wallpapers, system monitor and font defaults are their own items. Hyprland and the GTK settings
  only apply the theme, icons and cursor that are installed, so declined items don't override yours
- Shell fallbacks: normal wallpaper if the ASCII one can't be made, any installed system monitor
  (or btop / top), a clear message if the screenshot tools are missing
- NetworkManager is only turned on if no other network manager is in use
- Everything in the repo is in English: comments, script messages, file and folder names
  (`scripts/screenshot.sh region|edit|text|color`, `greeter/install.sh`, `~/Pictures/Screenshots`,
  `~/Videos/Recordings`, `~/Documents/Notes`)
- A failing item no longer stops the installer: it's reported, the rest goes on, and a summary
  lists what to retry. Same for AUR packages
- Fresh-system fixes: the icon theme creates `~/.local/share/icons`, the GTK theme is configured
  after the icons, `gsettings` can't make it fail, scripts follow `XDG_DATA_HOME` / `XDG_CONFIG_HOME`
- Shell: the AI chat, calculator and file search say what to install when their tool is missing
  (they used to wait forever); the network section hides without NetworkManager; the lock screen
  falls back to the normal wallpaper; the wallpaper picker explains where to put images
- Login screen `--uninstall` works on systems that had no display manager (back to the TTY)
- No display manager (a minimal install that boots to the text console): the login screen is
  preselected, and if it's left out the installer says to type `start-hyprland` after logging in
- Works on any GPU: screen recording uses NVENC only with NVIDIA (libx264 otherwise)
- Update button uses paru, yay or pacman, whichever is installed
- Backup status (btrbk) only appears if btrbk is configured; no false warnings without it
- Neutral defaults: dock starts with kitty only, cheat sheet no longer names specific apps
- An existing `~/.config/hypr/hyprland.conf` is set aside on install (restored on uninstall)
