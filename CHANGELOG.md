# Changelog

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
- Works on any GPU: screen recording uses NVENC only with NVIDIA (libx264 otherwise)
- Update button uses paru, yay or pacman, whichever is installed
- Backup status (btrbk) only appears if btrbk is configured; no false warnings without it
- Neutral defaults: dock starts with kitty only, cheat sheet no longer names specific apps
- An existing `~/.config/hypr/hyprland.conf` is set aside on install (restored on uninstall)
