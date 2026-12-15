# dotfiles

Mi escritorio: CachyOS + Hyprland + **mi-shell** (Quickshell/QML). English: [README.md](README.md)

## Instalación

En un CachyOS recién instalado (o Arch), desde una terminal o una TTY:

```sh
sudo pacman -S --needed git
git clone https://github.com/quietcoil/dotfiles ~/dotfiles
~/dotfiles/install.sh
```

Sale una lista para elegir qué instalar (con la descripción de cada cosa y qué es obligatorio); luego
enseña el plan y pide confirmación. Instala los paquetes (pacman -Syu y, del AUR, paru, que prepara si
falta), detecta el hardware y enlaza las configs. Drivers gráficos: en CachyOS con su `chwd`; en Arch, Mesa/Vulkan
para Intel y AMD, el driver abierto de NVIDIA (DKMS) desde Turing, y el microcódigo de la CPU. Bluetooth y
Portátil (batería en la barra, teclas de brillo) solo vienen marcados si existe ese hardware; lo que
estorbe se guarda como `<archivo>.mi-shell.bak`. `--yes` instala lo de por defecto sin preguntar,
`--dry-run` solo enseña el plan, `--list` lista todo, `--uninstall` lo deshace (los paquetes se quedan). Si el sistema no tiene pantalla de login
(arranca en la consola de texto), la de mi-shell viene marcada; si la quitas, entra en la consola y escribe `start-hyprland`. Lo propio de cada máquina (monitores, teclado, NVIDIA, apps) va en
`~/.config/hypr/local.lua`, fuera del repo (plantilla: `hypr/local.example.lua`).
Paquetes necesarios y opcionales: ver [README.md](README.md#-install).

| Ruta | Qué es |
|---|---|
| `quickshell/mi-shell/` | el shell (enlazado en `~/.config/quickshell/mi-shell`) |
| `install.sh` | instalador: enlaces, copias de seguridad, `--dry-run`, `--uninstall` |
| `hypr/hyprland.lua` | config de Hyprland (enlazada en `~/.config/hypr/hyprland.lua`); lo de cada máquina en `~/.config/hypr/local.lua` |
| `hypr/hypridle.conf` | bloqueo y apagado de pantalla por inactividad |
| `kitty/kitty.conf` | terminal con la paleta EVA Nothing |
| `gtk/MiShell/` | tema GTK (lo instala `scripts/gtk-theme.sh`) |
| `claude/hooks.json` | hooks de Claude Code (`./install.sh --with hooks`): avisos de agentes (`scripts/claude-notify.sh`): una tarjeta por agente que se actualiza (✓ DONE / ● NEEDS YOU), título de la sesión, resumen de la respuesta, cuánto tardó, sonido y botón GO TO WINDOW |
| `scripts/gtk-theme.sh` | tema GTK "MiShell" (paleta EVA Nothing, cuadrado) para Nautilus y demás |
| `scripts/icon-theme.sh` | crea el tema de iconos YAMIS-Nothing (YAMIS con la paleta) |
| `greeter/` | pantalla de inicio de sesión (greetd + Quickshell), gemela del bloqueo; `./install.sh --with greeter` (o `sudo greeter/install.sh [fondo.png]`; `--uninstall` vuelve al gestor de antes) |
| `vesktop/mi-shell.css` | tema de Vesktop (Discord) con el diseño del shell: negro y grises, esquinas rectas, letra mono, etiquetas `// HUD`; `scripts/vesktop-theme.py` le añade tu acento y el fondo en ASCII y lo escribe en `~/.config/vesktop/themes/` (mi-shell lo rehace al cambiar acento o fondo) |
| `scripts/helium-widevine.sh` | DRM en Helium (Netflix…): copia Widevine de `chromium-widevine` al perfil; repetir al actualizar ese paquete |
| `scripts/screenshot.sh` | capturas con grim/slurp: guarda en ~/Pictures/Screenshots, copia y avisa |
| `scripts/kill-app.sh` | cierre completo de la app de la ventana activa (Super+Shift+C) |
| `scripts/remove-kde.sh` | quita el escritorio Plasma, deja las apps KDE que se usan en Hyprland |

## Atajos

| Atajo | Acción |
|---|---|
| Super+Enter / Super+Q | terminal (kitty) |
| Super+E · Super+B | gestor de archivos · navegador (`apps` en `local.lua`) |
| Super+R | lanzador: apps (también por iniciales, «vsc»), `= 2^10` / `10 usd to eur` calculadora (Enter copia), `> cmd` ejecutar (Ctrl+Enter en terminal), `? texto` buscar en la web |
| Super+A | chat IA (Claude / local): ↑ recupera la pregunta anterior, Esc para la respuesta, COPY en cada mensaje |
| Super+N | notas (vault en ~/Documents/Notes, un .md por nota) + portapapeles |
| Super+Tab | ventanas de todos los escritorios, en directo (flechas + Enter, arrastrar o 1-9 para moverlas) |
| Super+D | **escritorio de desarrollo** (el 5) con barra lateral: proyectos de ~/Projects (abrir Claude / terminal / VS Code) y sus ventanas; ya en él, abre / cierra la barra |
| Super+Shift+D | llevar la ventana al escritorio de desarrollo |
| Super+H (o Super+F1) | chuleta con todos los atajos |
| Super+I | ajustes del shell: color de acento, fondo, apps del dock, barra, luz nocturna, ciudad del tiempo |
| Super+Shift+R | grabar la pantalla con sonido (wf-recorder; NVENC en NVIDIA) → ~/Videos/Recordings; otra vez = parar |
| Super+Shift+G | modo juego: CPU a máxima velocidad (perfil «performance»), sin animaciones, blur ni transparencias, sin avisos (salvo urgentes) ni espectro; otra vez = volver |
| Super+Shift+E | captura de zona y pintar / tapar encima (satty) |
| Super+Shift+T | copiar el texto de una zona de la pantalla (OCR, tesseract) |
| Super+Shift+P | cuentagotas: copia el color del píxel (hyprpicker) |
| Super+Escape | centro de control: sonido, Bluetooth, red/VPN, **notificaciones (historial + no molestar)**, sistema |
| Super+L | bloquear (pantalla propia) |
| Super+W | fondo normal ⇄ ASCII (se "imprime" como en una impresora 3D) |
| Super+C · V · F · M | cerrar · flotante · pantalla completa · maximizar |
| Super+Shift+C | cerrar la app del todo (`scripts/kill-app.sh`: SIGTERM, y SIGKILL si no responde en 2 s) |
| Super+G · , · . | agrupar en pestañas · pestaña anterior · siguiente |
| Super+flechas (+Shift) | mover foco (mover ventana) |
| Super+1…9 (+Shift) | ir a escritorio (llevar ventana) |
| Impr · Super+Shift+S | captura de pantalla entera · de una zona (`scripts/screenshot.sh`) |

Además: aviso en pantalla al cambiar el volumen (teclas multimedia, rueda en la barra); notificaciones con
icono, acciones de la app y pausa al pasar el ratón; clic central en el dock = otra ventana de esa app.

Por IPC (para atajos o scripts): `qs -c mi-shell ipc call toggle dnd|caffeine|night|mic|game|state`,
`qs -c mi-shell ipc call ui dismiss` (cerrar todas las notificaciones).

Lanzador (Super+R): `=` calculadora · `>` ejecutar · `?` web · `/` archivos · `:` emoji · `#` portapapeles.

## Bluetooth al cerrar sesión
Para que los auriculares no se desconecten al cerrar sesión hacen falta tres cosas:
`loginctl enable-linger` (el sonido sigue vivo entre sesiones),
`wireplumber/wireplumber.conf.d/90-bluetooth-session.conf` (`./install.sh --with bt-session`)
y `sudo greeter/no-sound.sh` (la pantalla de login no arranca su propio sonido).

## Dependencias opcionales
- `satty` — pintar sobre capturas · `tesseract-data-spa` — OCR en español · `fd` — archivos en el lanzador
- `wf-recorder` — grabar la pantalla · `hyprsunset` — luz nocturna · `pacman-contrib` (`checkupdates`) — actualizaciones en la barra
- `mangohud` — límite de 60 FPS en los juegos (`mangohud %command%` en Steam; `Shift_L+F1` = sin límite) para que la voz y un stream de Discord no se corten · `power-profiles-daemon` — el modo juego pone la CPU en «performance»
- `libqalculate` (`qalc`) — calculadora y conversiones del lanzador
- `cava` — espectro de audio en la barra
- `spotify-launcher` — Spotify (aparece en la barra vía MPRIS)
- `ollama-cuda` + `ollama pull qwen2.5:7b` — modelo local en el chat
