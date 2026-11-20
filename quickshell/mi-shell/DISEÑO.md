# mi-shell — diseño

> Simple, bonito, cómodo para el día a día. Retro + moderno, un toque cyberpunk.
> EVA-01 / Nothing / brutalismo.

## Principios

1. **Funcional primero.** Todo lo que está en pantalla se usa a diario. Nada decorativo que estorbe.
2. **Brutalismo limpio.** Esquinas a 0 px, bordes de 1–2 px visibles, bloques sólidos, sin sombras ni degradados ni desenfoques.
3. **Retro-futuro.** Tipografía de matriz de puntos y monoespaciada, etiquetas en MAYÚSCULAS, detalles tipo HUD/terminal (`[ 01 ]`, `//`, `>_`).
4. **Un solo acento.** Negro y gris; el rojo solo para lo activo o importante. El verde EVA, para estados "OK".
5. **Animaciones mínimas.** Solo transiciones cortas (≤150 ms) donde ayudan a entender qué pasó. Nada de rebotes.
6. **Teclado y ratón.** Todo se abre con atajo *y* con clic.

## Paleta (EVA Nothing)

| Uso              | Color     |
|------------------|-----------|
| Fondo            | `#000000` |
| Superficie       | `#0e0e0e` |
| Superficie alta  | `#1a1a1a` |
| Borde            | `#2a2a2a` |
| Texto            | `#f0f0f0` |
| Texto apagado    | `#808080` |
| Acento (rojo)    | `#d71921` |
| OK (verde EVA)   | `#7fb03a` |
| Aviso (naranja)  | `#e28c2f` |

## Tipografía

- **Doto** — números grandes (reloj, porcentajes) y titulares.
- **JetBrains Mono Nerd Font** — todo lo demás (texto de la interfaz e iconos Nerd Font).

## Estructura de la pantalla

```
┌──────────────────────────────────────────────────────────────────┐
│ [1][2][3][4]  ▁▃▅▇▅▃▁ ARTISTA — CANCIÓN     22:45   ◧ ⏻ 🔊 ᛒ  │ ← barra superior
├──────────────────────────────────────────────────────┬───────────┤
│                                                      │ NOTAS     │
│                                                      │ ───────── │
│                    ventanas                          │ texto…    │ ← panel lateral
│                                                      │ PORTAPAP. │   (se abre y cierra)
│                                                      │ ───────── │
│                                                      │ item 1    │
│              ┌──────────────────────┐                │ item 2    │
│              │ ▣  ▣  ▣  ▣  ▣  │ ▣  ▣ │                │           │
└──────────────┴──────────────────────┴────────────────┴───────────┘
                         ↑ dock estilo macOS (apps fijadas | abiertas)
```

## Piezas y hoja de ruta

Cada fase es pequeña y termina con algo que funciona. Marca `[x]` al acabar.

### Fase 0 — Fundamentos
- [ ] Barra vacía arriba (`PanelWindow`), colores de la paleta
- [ ] `Theme.qml`: un singleton con colores y fuentes (un único sitio para cambiarlos)
- [ ] Reloj con Doto (`SystemClock`)

### Fase 1 — Barra superior útil
- [ ] Escritorios de Hyprland, clicables (`Quickshell.Hyprland`)
- [ ] Título de la ventana activa
- [ ] Volumen (`Quickshell.Services.Pipewire`), con rueda del ratón
- [ ] Bandeja del sistema (`Quickshell.Services.SystemTray`)

### Fase 2 — Música
- [ ] Canción actual (`Quickshell.Services.Mpris`): artista y título, clic para pausar
- [ ] Espectro de audio con barras (programa `cava` en modo raw → `Process`)
      — solo visible mientras suena algo

### Fase 3 — Dock abajo
- [ ] Apps fijadas (lista propia) + abiertas (`Hyprland.toplevels`)
- [ ] Indicador de app abierta y de app enfocada (en rojo)
- [ ] Clic para abrir o enfocar

### Fase 4 — Panel lateral derecho
- [ ] Panel que se abre y cierra con un atajo (`GlobalShortcut` + `hyprctl`)
- [ ] Notas rápidas: un `TextArea` guardado en `~/notes.md` (`FileView`)
- [ ] Historial del portapapeles (`cliphist list`), clic para copiar

### Fase 5 — Para programar
- [ ] Temporizador de foco tipo Pomodoro en la barra
- [ ] Estado de git del proyecto actual (rama, cambios)
- [ ] Indicador o atajo de "modo sin IA" para sesiones de programar a mano

### Más adelante (ideas)
- Lanzador de apps propio
- Notificaciones propias
- Pantalla de bloqueo
