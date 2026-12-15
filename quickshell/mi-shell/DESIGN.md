# mi-shell — design

> Simple, good-looking, comfortable for every day. Retro + modern, a touch of cyberpunk.
> EVA-01 / Nothing / brutalism.

## Principles

1. **Function first.** Everything on screen gets used daily. Nothing decorative that gets in the way.
2. **Clean brutalism.** 0 px corners, visible 1–2 px borders, no shadows or gradients.
   **Dark glass:** the bar, panels and windows are slightly translucent with blur behind them
   (`Theme.glass` / `glassHi` and Hyprland's blur). Inner blocks are solid.
3. **Retro-future.** Dot-matrix and monospace type, UPPERCASE labels, HUD/terminal details (`[ 01 ]`, `//`, `>_`).
4. **A single accent.** Black and gray; red only for what's active or important. EVA green for "OK" states.
5. **Minimal animation.** Only short transitions (≤150 ms) where they help you understand what happened. No bounces.
6. **Keyboard and mouse.** Everything opens with a shortcut *and* with a click.

## Palette (EVA Nothing)

| Use              | Color     |
|------------------|-----------|
| Background       | `#000000` |
| Surface          | `#0e0e0e` |
| Raised surface   | `#1a1a1a` |
| Border           | `#2a2a2a` |
| Text             | `#f0f0f0` |
| Dim text         | `#808080` |
| Accent (red)     | `#d71921` |
| OK (EVA green)   | `#7fb03a` |
| Warning (orange) | `#e28c2f` |

## Type

- **Doto** — big numbers (clock, percentages) and headings.
- **JetBrains Mono Nerd Font** — everything else (interface text and Nerd Font icons).

## Screen layout

```
┌──────────────────────────────────────────────────────────────────┐
│ [1][2][3][4]  ▁▃▅▇▅▃▁ ARTIST — SONG         22:45   ◧ ⏻ 🔊 ᛒ  │ ← top bar
├──────────────────────────────────────────────────────┬───────────┤
│                                                      │ NOTES     │
│                                                      │ ───────── │
│                    windows                           │ text…     │ ← side panel
│                                                      │ CLIPBOARD │   (opens and closes)
│                                                      │ ───────── │
│                                                      │ item 1    │
│              ┌──────────────────────┐                │ item 2    │
│              │ ▣  ▣  ▣  ▣  ▣  │ ▣  ▣ │                │           │
└──────────────┴──────────────────────┴────────────────┴───────────┘
                         ↑ macOS-style dock (pinned | open apps)
```

## Pieces and roadmap

Each phase is small and ends with something that works. Mark `[x]` when done.

### Phase 0 — Foundations
- [x] Empty bar at the top (`PanelWindow`), palette colors
- [x] `Theme.qml`: a singleton with colors and fonts (one place to change them)
- [x] Clock in Doto (`SystemClock`)

### Phase 1 — A useful top bar
- [x] Hyprland workspaces, clickable (`Quickshell.Hyprland`)
- [x] Active window title
- [x] Volume (`Quickshell.Services.Pipewire`), with the mouse wheel

### Phase 2 — Music
- [x] Current song (`Quickshell.Services.Mpris`): artist and title, click to pause
- [x] Audio spectrum bars (`cava` in raw mode → `Process`)
      — only shown while something plays

### Phase 3 — Dock at the bottom
- [x] Pinned apps (own list) + open ones (`Hyprland.toplevels`)
- [x] Open-app and focused-app indicators (in red)
- [x] Click to open or focus

### Phase 4 — Right side panel
- [x] A panel that opens and closes with a shortcut (`GlobalShortcut` + `hyprctl`)
- [x] Quick notes: a vault in `~/Documents/Notes`, one `.md` per note (`FileView`)
- [x] Clipboard history (`cliphist list`), click to copy

### Phase 5 — For programming
- [x] Git status of the projects (branch, changes) — in the CODE bar (Super+D)

### Later (ideas)
- [x] Own app launcher
- [x] Own notifications
- [x] Lock screen
- [x] On-screen volume display (OSD)
- [x] Notifications: actions, icons, history and "do not disturb"
- [x] Launcher: calculator, commands and web search
- [x] Quick toggles: do not disturb, caffeine (no locking), night light (hyprsunset), microphone
- [x] Recording indicator in the bar (red = an app is using the microphone)
- [x] Shortcut cheat sheet (Super+F1)
- [x] Settings without touching code (Super+I): accent, wallpaper, dock, bar, night light, weather
- [x] Pending updates in the bar · screen recording · weather in the calendar
- [x] Keyboard in the panels (Tab + focus frame) · filter in Super+Tab · thumbnails in the clipboard
- [x] Notification history on disk, with expiry (1·3·7·30 days in Settings)
- [x] Compact sensors in the bar: temperature + usage line; details on hover
- [x] Game mode (Super+Shift+G): restores Hyprland's exact values and the power profile, even if the shell restarts
- [x] Per-app mixer in the control center: volume, mute and output for each one
- [x] Backup status (btrbk) in the control center, warning if they fail or are >2 days old
- [x] Audio outputs in a drop-down row
- [x] Screenshots: edit (satty), OCR, color picker · launcher: / files, : emoji, # clipboard

### Performance (measured)
- Nothing in the bar animates at 60 fps: the vinyl turns in steps with the spectrum (cava's 20 fps).
  With music playing: Quickshell ~9.5 % → ~3 % of a core, GPU 38 W → 13 W.
