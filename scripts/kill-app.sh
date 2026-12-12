#!/bin/sh
# Fully quit the active window's app (Super+Shift+C in Hyprland).
# Ends the process, not just the window: SIGTERM first (the app exits cleanly and saves,
# e.g. Helium's tabs); if it's still alive after 2 s, SIGKILL.
pid="$(hyprctl activewindow -j | jq -r '.pid // empty')"
[ -n "$pid" ] && [ "$pid" -gt 1 ] || exit 0
kill -TERM "$pid" 2>/dev/null || exit 0
for _ in 1 2 3 4 5 6 7 8 9 10; do
  kill -0 "$pid" 2>/dev/null || exit 0
  sleep 0.2
done
kill -KILL "$pid" 2>/dev/null
