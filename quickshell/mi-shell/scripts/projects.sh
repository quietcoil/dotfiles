#!/usr/bin/env bash
# Proyectos de una carpeta (por defecto ~/Projects), del más reciente al más antiguo.
# Una línea por proyecto:  nombre<TAB>ruta<TAB>rama<TAB>cambios<TAB>último commit<TAB>mtime
root="${1:-$HOME/Projects}"
for d in "$root"/*/; do
    [[ -d $d ]] || continue
    d="${d%/}"; n="${d##*/}"
    b=""; c=0; l=""
    if git -C "$d" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        b="$(git -C "$d" branch --show-current 2>/dev/null)"
        c="$(git -C "$d" status --porcelain 2>/dev/null | wc -l)"
        l="$(git -C "$d" log -1 --format=%cr 2>/dev/null)"
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$n" "$d" "${b:--}" "$c" "${l:--}" "$(stat -c %Y "$d")"
done | sort -t$'\t' -k6,6nr
