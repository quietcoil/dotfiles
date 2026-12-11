# mi-shell — diseño

> Simple, bonito, cómodo para el día a día. Retro + moderno, un toque cyberpunk.
> EVA-01 / Nothing / brutalismo.

## Principios

1. **Funcional primero.** Todo lo que está en pantalla se usa a diario. Nada decorativo que estorbe.
2. **Brutalismo limpio.** Esquinas a 0 px, bordes de 1–2 px visibles, sin sombras ni degradados.
   **Cristal oscuro:** barra, paneles y ventanas son un poco translúcidos con desenfoque detrás
   (`Theme.glass` / `glassHi` y el blur de Hyprland). Los bloques interiores sí son sólidos.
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
- [x] Barra vacía arriba (`PanelWindow`), colores de la paleta
- [x] `Theme.qml`: un singleton con colores y fuentes (un único sitio para cambiarlos)
- [x] Reloj con Doto (`SystemClock`)

### Fase 1 — Barra superior útil
- [x] Escritorios de Hyprland, clicables (`Quickshell.Hyprland`)
- [x] Título de la ventana activa
- [x] Volumen (`Quickshell.Services.Pipewire`), con rueda del ratón

### Fase 2 — Música
- [x] Canción actual (`Quickshell.Services.Mpris`): artista y título, clic para pausar
- [x] Espectro de audio con barras (programa `cava` en modo raw → `Process`)
      — solo visible mientras suena algo

### Fase 3 — Dock abajo
- [x] Apps fijadas (lista propia) + abiertas (`Hyprland.toplevels`)
- [x] Indicador de app abierta y de app enfocada (en rojo)
- [x] Clic para abrir o enfocar

### Fase 4 — Panel lateral derecho
- [x] Panel que se abre y cierra con un atajo (`GlobalShortcut` + `hyprctl`)
- [x] Notas rápidas: vault en `~/Documents/notas`, un `.md` por nota (`FileView`)
- [x] Historial del portapapeles (`cliphist list`), clic para copiar

### Fase 5 — Para programar
- [x] Estado de git de los proyectos (rama, cambios) — en la barra CODE (Super+D)

### Más adelante (ideas)
- [x] Lanzador de apps propio
- [x] Notificaciones propias
- [x] Pantalla de bloqueo
- [x] Aviso de volumen en pantalla (OSD)
- [x] Notificaciones: acciones, iconos, historial y "no molestar"
- [x] Lanzador: calculadora, comandos y búsqueda web
- [x] Interruptores rápidos: no molestar, cafeína (sin bloqueo), luz nocturna (hyprsunset), micrófono
- [x] Indicador de grabación en la barra (rojo = una app usa el micrófono)
- [x] Chuleta de atajos (Super+F1)
- [x] Ajustes sin tocar código (Super+I): acento, fondo, dock, barra, luz nocturna, tiempo
- [x] Actualizaciones pendientes en la barra · grabar la pantalla · el tiempo en el calendario
- [x] Teclado en los paneles (Tab + marco de foco) · filtrar en Super+Tab · miniaturas en el portapapeles
- [x] Historial de notificaciones en disco, con caducidad (1·3·7·30 días en Ajustes)
- [x] Sensores compactos en la barra: temperatura + raya de uso; el detalle al pasar el ratón
- [x] Modo juego (Super+Shift+G): restaura los valores exactos de Hyprland, aunque el shell se reinicie
- [x] Mezclador por app en el centro de control: volumen, silencio y salida de cada una
- [x] Estado de las copias (btrbk) en el centro de control, aviso si fallan o llevan >2 días
- [x] Salidas de audio en una fila desplegable
- [x] Capturas: editar (satty), OCR, cuentagotas · lanzador: / archivos, : emoji, # portapapeles

### Rendimiento (medido)
- Nada en la barra se anima a 60 fps: el vinilo gira a saltos con el espectro (20 fps de cava).
  Con música: Quickshell ~9,5 % → ~3 % de un núcleo, GPU 38 W → 13 W.
