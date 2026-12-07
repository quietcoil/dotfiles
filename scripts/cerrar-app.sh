#!/bin/sh
# Cierre completo de la app de la ventana activa (Super+Shift+C en Hyprland).
# Termina el proceso, no solo la ventana: primero SIGTERM (la app sale limpia y guarda,
# p. ej. las pestañas de Helium); si a los 2 s sigue viva, SIGKILL.
pid="$(hyprctl activewindow -j | jq -r '.pid // empty')"
[ -n "$pid" ] && [ "$pid" -gt 1 ] || exit 0
kill -TERM "$pid" 2>/dev/null || exit 0
for _ in 1 2 3 4 5 6 7 8 9 10; do
  kill -0 "$pid" 2>/dev/null || exit 0
  sleep 0.2
done
kill -KILL "$pid" 2>/dev/null
