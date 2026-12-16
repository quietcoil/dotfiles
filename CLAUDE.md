# dotfiles: mi-shell

A Hyprland desktop for CachyOS/Arch: a Quickshell shell (`quickshell/mi-shell`), Lua Hyprland
config, a greetd login screen, themes, and an installer. Public repo. The README is the user doc.

## Ground rules
- **Public repo.** No usernames, home paths (`/home/...`), hostnames, IPs or personal details.
  Use `~`, `$HOME`, `${XDG_CONFIG_HOME:-$HOME/.config}`.
- **English everywhere** (code, comments, UI strings, commits). `README.es.md` is the only Spanish
  file. Some older files still have Spanish: translate what you touch, don't copy the style.
- **Live repo:** configs are symlinked from here into `~/.config`. Never `git switch`/checkout another
  branch in this working tree (Hyprland reloads into a missing file). Use `git worktree` or
  `git branch -f <b> main` to move branches.
- Commit messages: short imperative summary of the user-visible change (see `git log`).
- Keep `README.md` (and `README.es.md` when relevant) in sync with features, binds and install items.

## Layout
- `quickshell/mi-shell/`: `shell.qml` (entry), `Config.qml`, `Theme.qml`, `Settings.qml`,
  `modules/` (UI), `services/` (data), `components/`. Design notes and principles: `DESIGN.md`.
- `hypr/hyprland.lua` (+ `local.example.lua`; per-machine `~/.config/hypr/local.lua` is untracked),
  `hypr/hypridle.conf`.
- `install.sh`: the installer (`--help`, `--dry-run`, `--list`). `SYSROOT=` fakes `/etc`, `/sys`
  and `/proc` for tests.
- `greeter/`: greetd + Quickshell login. `scripts/`: theme generators, helpers.
  `claude/hooks.json`: notification hooks (`@DOTFILES@` gets replaced at install).

## Verify before saying it works
- Hyprland: `Hyprland --verify-config -c hypr/hyprland.lua`. After editing binds, check
  `hyprctl binds -j`; if the bind is missing, `hyprctl reload`.
- Quickshell reloads only when **`shell.qml`'s content** changes. Editing a module alone doesn't
  trigger it. Confirm "Reloading configuration" in `qs log -c mi-shell`. A failed reload keeps the old config.
- Panels: `qs -c mi-shell ipc call ui <panel>` then a `grim` screenshot. Toggles:
  `qs -c mi-shell ipc call toggle dnd|caffeine|night|mic|game|state`.
- `wtype -M logo` doesn't trigger Hyprland binds, so it can't test shortcuts. When typing into panels,
  make sure focus isn't on a real note.
- Installer: `./install.sh --dry-run` (and with `--only <item>`).
- `bash -n` on edited scripts (and `shellcheck` if installed); `python3 -m py_compile` on Python helpers.

## Design constraints
- EVA/Nothing look: black, dot-matrix, **square corners**, one accent color (see `DESIGN.md`).
- Performance: nothing in the bar animates at 60 fps (bar + blur redraw is expensive). Use stepped
  updates. Measured numbers are in `DESIGN.md`.
- Hyprland Lua: `hl.dsp.window.move` only moves the active window and ignores unknown keys. For other
  windows use `hyprctl --batch` (focus → move → focus back).
- Don't design binds around F-keys (many compact keyboards need Fn).
- The user starts GUI apps, never Claude's shell. Reloads via `hyprctl`/`qs` IPC are fine.
