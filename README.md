# dotfiles

Mi escritorio: CachyOS + Hyprland + **mi-shell** (Quickshell/QML).

| Ruta | Qué es |
|---|---|
| `quickshell/mi-shell/` | el shell (enlazado en `~/.config/quickshell/mi-shell`) |
| `hypr/hyprland.lua` | config de Hyprland para mi-shell |
| `scripts/usar-shell.sh` | cambiar entre mi-shell y Frameshell |
| `scripts/tema-gtk.sh` | tema GTK "MiShell" (paleta EVA Nothing, cuadrado) para Nautilus y demás |
| `scripts/tema-iconos.sh` | crea el tema de iconos YAMIS-Nothing (YAMIS con la paleta) |

## Atajos

| Atajo | Acción |
|---|---|
| Super+Enter / Super+Q | terminal (kitty) |
| Super+E · Super+B | Dolphin · Helium |
| Super+R | lanzador |
| Super+A | chat IA (Claude / local) |
| Super+N | notas + portapapeles |
| Super+Tab | vista de agentes (todas las ventanas en directo) |
| Super+Escape | centro de control |
| Super+L | bloquear |
| Super+W | fondo normal ⇄ ASCII (se "imprime" como en una impresora 3D) |
| Super+C · V · F · M | cerrar · flotante · pantalla completa · maximizar |
| Super+G · , · . | agrupar en pestañas · pestaña anterior · siguiente |
| Super+flechas (+Shift) | mover foco (mover ventana) |
| Super+1…9 (+Shift) | ir a escritorio (llevar ventana) |
| Super+S (+Shift) | escritorio "bolsillo" |

## Dependencias opcionales
- `cava` — espectro de audio en la barra
- `spotify-launcher` — Spotify (aparece en la barra vía MPRIS)
- `ollama-cuda` + `ollama pull qwen2.5:7b` — modelo local en el chat
