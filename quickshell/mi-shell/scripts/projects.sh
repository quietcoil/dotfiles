#!/usr/bin/env bash
# Projects in a folder (~/Projects by default), newest first.
# One line per project:  name<TAB>path<TAB>branch<TAB>changes<TAB>last commit<TAB>mtime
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
