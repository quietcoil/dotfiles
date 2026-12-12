-- ════════════════════════════════════════════════════════════════════════
--  Hyprland — configuración para mi-shell  (Hyprland 0.55+, configuración en Lua)
--  Enlazado en ~/.config/hypr/hyprland.lua (./install.sh)
--  Comprobar sin aplicar:  Hyprland --verify-config -c ~/.config/hypr/hyprland.lua
--
--  Lo propio de cada máquina (monitores, teclado, NVIDIA, apps) va en ~/.config/hypr/local.lua,
--  fuera del repo. Plantilla y opciones: hypr/local.example.lua
-- ════════════════════════════════════════════════════════════════════════

-- carpeta del repo: la ruta real de este archivo, sin "/hypr/hyprland.lua". Hyprland lo carga por el
-- enlace (~/.config/hypr/hyprland.lua), así que hay que seguirlo hasta el repo con readlink -f
local function realpath(p)
    local ok, h = pcall(io.popen, "readlink -f '" .. p:gsub("'", "'\\''") .. "'")
    if not ok or not h then return p end
    local r = h:read("*l"); h:close()
    return (r and r ~= "") and r or p
end
local repo = realpath(debug.getinfo(1, "S").source:sub(2)):match("^(.*)/hypr/[^/]+$") or "."

-- ajustes de esta máquina (si no hay, valores por defecto; si tiene un error, se avisa y se ignora)
local function load_local()
    local path = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr/local.lua"
    local f = io.open(path, "r")
    if not f then return {} end
    f:close()
    local ok, res = pcall(dofile, path)
    if ok and type(res) == "table" then return res end
    print("mi-shell: " .. path .. " ignored: " .. tostring(res))
    return {}
end
local user = load_local()
local apps = user.apps or {}

local qs       = "qs -c mi-shell"
local ui       = qs .. " ipc call ui "          -- paneles del shell
local terminal = apps.terminal or "kitty"
local files    = apps.files    or "xdg-open " .. os.getenv("HOME")     -- el gestor de archivos por defecto
local browser  = apps.browser  or "xdg-open https://"                  -- el navegador por defecto
local captura  = "'" .. repo .. "/scripts/captura.sh'"

-- ── pantalla ──────────────────────────────────────────────────────────────
for _, m in ipairs(user.monitors or { { output = "", mode = "preferred", position = "auto", scale = 1 } }) do
    hl.monitor(m)
end

-- ── temas: solo los que estén instalados (./install.sh los deja elegir; si no, los tuyos) ──
local home = os.getenv("HOME")
local function exists(p) local f = io.open(p, "r"); if f then f:close(); return true end; return false end
local function installed(kind, name)     -- en tu carpeta o en la del sistema
    local d = os.getenv("XDG_DATA_HOME") or (home .. "/.local/share")
    return exists(d .. "/" .. kind .. "/" .. name .. "/index.theme") or exists("/usr/share/" .. kind .. "/" .. name .. "/index.theme")
end
local cursor   = installed("icons", "Simp1e-Adw-Dark") and "Simp1e-Adw-Dark" or nil
local gtkTheme = installed("themes", "MiShell")
local icons    = installed("icons", "YAMIS-Nothing")

-- ── entorno (Wayland; NVIDIA si local.lua lo pide) ─────────────────────────
if cursor then
    hl.env("XCURSOR_THEME",   cursor)
    hl.env("XCURSOR_SIZE",    "24")
    hl.env("HYPRCURSOR_SIZE", "24")
end
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
if user.nvidia then
    hl.env("LIBVA_DRIVER_NAME", "nvidia")
    hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
    hl.env("NVD_BACKEND", "direct")
    hl.config({ cursor = { no_hardware_cursors = 1 } })   -- evita el cursor invisible
end
for k, v in pairs(user.env or {}) do hl.env(k, v) end

-- ── arranque ──────────────────────────────────────────────────────────────
hl.on("hyprland.start", function()
    hl.exec_cmd(qs)                                                  -- barra, dock, paneles, notificaciones
    hl.exec_cmd("systemctl --user start hyprpolkitagent")            -- ventanas de contraseña (polkit)
    hl.exec_cmd("hypridle")                                          -- bloquear / apagar pantalla por inactividad (hypridle.conf)
    hl.exec_cmd("wl-clip-persist --clipboard regular")               -- lo copiado sobrevive al cerrar la app
    hl.exec_cmd("wl-paste --type text  --watch cliphist store")      -- historial del portapapeles
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    if cursor then hl.exec_cmd("hyprctl setcursor " .. cursor .. " 24") end
    -- apps GTK con el tema MiShell (scripts/tema-gtk.sh); KDE puede cambiarlo al iniciar su sesión
    if gtkTheme then
        hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme MiShell")
        hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme prefer-dark")
    end
    if icons then hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme YAMIS-Nothing") end
end)

-- ── aspecto: cuadrado, bordes finos, transparencia suave ──────────────────
hl.config({
    general = {
        gaps_in     = 4,
        gaps_out    = 8,
        border_size = 1,
        col = {
            active_border   = "rgba(d71921ff)",     -- rojo EVA/Nothing: la ventana activa
            inactive_border = "rgba(2a2a2aff)",
        },
        resize_on_border = true,
        allow_tearing    = true,                    -- solo en las ventanas con immediate (los juegos): menos retraso
        layout           = "dwindle",
    },
    decoration = {
        rounding         = 0,                       -- ventanas cuadradas
        active_opacity   = 0.97,
        inactive_opacity = 0.90,
        fullscreen_opacity = 1.0,
        dim_inactive     = false,
        shadow = { enabled = false },
        blur = {
            enabled = true,
            size    = 6,
            passes  = 2,
            noise   = 0.02,
            vibrancy = 0.1,
        },
    },
    dwindle = { preserve_split = true },
    master  = { new_status = "master", mfact = 0.55 },
    animations = { enabled = true },
    input = {
        kb_layout    = user.kb_layout or "us",
        follow_mouse = 1,
        numlock_by_default = true,
        sensitivity  = 0,
    },
    misc = {
        force_default_wallpaper  = 0,
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        background_color         = "rgb(000000)",
        focus_on_activate        = true,
        middle_click_paste       = false,
        allow_session_lock_restore = true,          -- si el shell se cae con la pantalla bloqueada, se puede relanzar
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})

-- ── animaciones: suaves, sin rebotes (~250 ms) ────────────────────────────
hl.curve("salida",  { type = "bezier", points = { {0.16, 1},  {0.3, 1}  } })   -- desacelera al llegar
hl.curve("entrada", { type = "bezier", points = { {0.7, 0},   {0.84, 0} } })   -- acelera al irse
hl.curve("lineal",  { type = "bezier", points = { {0, 0},     {1, 1}    } })

hl.animation({ leaf = "global",      enabled = true, speed = 4,   bezier = "salida" })
hl.animation({ leaf = "windowsIn",   enabled = true, speed = 3,   bezier = "salida",  style = "popin 92%" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 2,   bezier = "entrada", style = "popin 92%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3,   bezier = "salida" })
hl.animation({ leaf = "border",      enabled = true, speed = 3,   bezier = "lineal" })
hl.animation({ leaf = "fade",        enabled = true, speed = 3,   bezier = "salida" })
hl.animation({ leaf = "layers",      enabled = true, speed = 3,   bezier = "salida",  style = "fade" })
hl.animation({ leaf = "layersIn",    enabled = true, speed = 2,   bezier = "salida" })    -- paneles: entran en ~200 ms
hl.animation({ leaf = "layersOut",   enabled = true, speed = 1.5, bezier = "entrada" })   -- y se van en ~150 ms
hl.animation({ leaf = "workspaces",  enabled = true, speed = 3,   bezier = "salida",  style = "slide" })

-- ── capas del shell: desenfoque detrás de la barra y los paneles ──────────
hl.layer_rule({
    name = "mi-shell-blur",
    match = { namespace = "^mi-shell-(bar|dock|chat|notes|control|launcher|notifications|tab|calendar|music|code|nowplaying|osd|overview|help|settings)$" },
    blur = true,
    ignore_alpha = 0.3,
})
-- cada panel entra desde donde vive: los laterales desde su borde, los de la barra hacia abajo,
-- los centrales con un "pop" corto. (Hyprland anima la capa entera: cero coste para el shell.)
hl.layer_rule({ name = "anim-derecha",   match = { namespace = "^mi-shell-notes$" },                         animation = "slide right" })
hl.layer_rule({ name = "anim-izquierda", match = { namespace = "^mi-shell-(chat|code)$" },                    animation = "slide left" })
hl.layer_rule({ name = "anim-barra",     match = { namespace = "^mi-shell-(control|music|calendar)$" },       animation = "slide top" })
hl.layer_rule({ name = "anim-centro",    match = { namespace = "^mi-shell-(launcher|help|settings)$" },       animation = "popin 94%" })
hl.layer_rule({ name = "anim-osd",       match = { namespace = "^mi-shell-osd$" },                           animation = "slide bottom" })
hl.layer_rule({     -- los paneles ya se dibujan solos: sin animación de Hyprland encima
    name = "mi-shell-no-anim",
    match = { namespace = "^mi-shell-(wallpaper|overview|dock)$" },
    no_anim = true,
})

-- ── reglas de ventanas ────────────────────────────────────────────────────
hl.window_rule({    -- mezclador de audio (botón AUDIO del centro de control): flotante
    name  = "flotantes",
    match = { class = "^org.pulseaudio.pavucontrol$" },
    float = true,
    size = "900 560",
})
hl.window_rule({    -- escritorio de desarrollo (Super+D): lo que abre la barra CODE (clase code-…) y VS Code
    name  = "escritorio-dev",
    match = { class = "^(code-.*|[Cc]ode)$" },
    workspace = "5",
})
hl.window_rule({    -- Steam y los juegos: escritorio 4, como en KDE
    name  = "steam-juegos",
    match = { class = "^(steam|steam_app_.*)$" },
    workspace = "4 silent",
})
hl.window_rule({    -- juegos a pantalla completa sin transparencia
    name  = "juegos-opacos",
    match = { class = "^steam_app_.*$" },
    opaque = true,
    fullscreen = true,
    immediate = true,       -- tearing permitido: el frame sale en cuanto está listo (menos input lag)
})
hl.window_rule({    -- selector de archivos (Abrir / Guardar de Helium, VS Code…): flotante y centrado
    name  = "selector-archivos",
    match = { class = "^xdg-desktop-portal-gtk$" },
    float = true,
    center = true,
    size = "1000 640",
})
hl.window_rule({    -- vídeo en ventana (Picture in Picture): flotante y siempre visible en todos los escritorios
    name  = "pip",
    match = { title = "^(Picture[ -]in[ -][Pp]icture|Imagen en imagen)$" },
    float = true,
    pin = true,
    keep_aspect_ratio = true,
})
hl.window_rule({    -- ventanas pequeñas de Steam (amigos, ajustes): flotantes, no ocupan medio escritorio
    name  = "steam-flotantes",
    match = { class = "^steam$", title = "^(Friends List|Lista de amigos|Steam Settings|Parámetros de Steam)$" },
    float = true,
})

-- ════════════════════════════════════════════════════════════════════════
--  ATAJOS   (SUPER = tecla Windows)
-- ════════════════════════════════════════════════════════════════════════
local M = "SUPER"

-- apps
hl.bind(M .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(M .. " + Q",      hl.dsp.exec_cmd(terminal))
hl.bind(M .. " + E",      hl.dsp.exec_cmd(files))
hl.bind(M .. " + B",      hl.dsp.exec_cmd(browser))

-- shell (mi-shell)
hl.bind(M .. " + R",      hl.dsp.exec_cmd(ui .. "launcher"))
hl.bind(M .. " + A",      hl.dsp.exec_cmd(ui .. "chat"))
hl.bind(M .. " + N",      hl.dsp.exec_cmd(ui .. "notes"))
hl.bind(M .. " + Tab",    hl.dsp.exec_cmd(ui .. "overview"))                      -- ventanas de los escritorios 1-9
hl.bind(M .. " + D",      hl.dsp.exec_cmd(ui .. "code"))                          -- escritorio de desarrollo (5) + barra de proyectos
hl.bind(M .. " + SHIFT + D", hl.dsp.window.move({ workspace = 5 }))              -- llevar la ventana al escritorio de desarrollo
hl.bind(M .. " + Escape", hl.dsp.exec_cmd(ui .. "control"))
hl.bind(M .. " + H",      hl.dsp.exec_cmd(ui .. "help"))                          -- chuleta de atajos (H de help)
hl.bind(M .. " + F1",     hl.dsp.exec_cmd(ui .. "help"))                          -- lo mismo (en teclados TKL la F1 pide Fn)
hl.bind(M .. " + I",      hl.dsp.exec_cmd(ui .. "settings"))                      -- ajustes del shell
hl.bind(M .. " + SHIFT + R", hl.dsp.exec_cmd(ui .. "record"))                     -- grabar la pantalla (otra vez = parar)
hl.bind(M .. " + SHIFT + G", hl.dsp.exec_cmd("qs -c mi-shell ipc call toggle game"))  -- modo juego
hl.bind(M .. " + L",      hl.dsp.exec_cmd(ui .. "lock"))                          -- pantalla de bloqueo propia
hl.bind(M .. " + W",      hl.dsp.exec_cmd(qs .. " ipc call wallpaper toggle"))   -- fondo normal ⇄ ASCII

-- ventanas
hl.bind(M .. " + C",         hl.dsp.window.close())
hl.bind(M .. " + SHIFT + C", hl.dsp.exec_cmd("'" .. repo .. "/scripts/cerrar-app.sh'"))  -- cierre completo de la app (SIGTERM, y SIGKILL si no responde)
hl.bind(M .. " + V",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(M .. " + F",         hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind(M .. " + M",         hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(M .. " + J",         hl.dsp.layout("togglesplit"))
hl.bind(M .. " + P",         hl.dsp.window.pseudo())

-- agentes: agrupar ventanas en pestañas (varias terminales en el mismo hueco)
hl.bind(M .. " + G",         hl.dsp.group.toggle())
hl.bind(M .. " + comma",     hl.dsp.group.prev())
hl.bind(M .. " + period",    hl.dsp.group.next())

-- mover el foco / la ventana con las flechas
for _, d in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(M .. " + " .. d,           hl.dsp.focus({ direction = d }))
    hl.bind(M .. " + SHIFT + " .. d,   hl.dsp.window.move({ direction = d }))
end

-- escritorios 1-9 (SHIFT = llevar la ventana)
for i = 1, 9 do
    hl.bind(M .. " + " .. i,           hl.dsp.focus({ workspace = i }))
    hl.bind(M .. " + SHIFT + " .. i,   hl.dsp.window.move({ workspace = i }))
end
hl.bind(M .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(M .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- capturas de pantalla, como en Windows (scripts/captura.sh: grim + slurp; Spectacle no funciona en Hyprland)
hl.bind(M .. " + SHIFT + S", hl.dsp.exec_cmd(captura .. " zona"))   -- seleccionar zona
hl.bind("Print",             hl.dsp.exec_cmd(captura))        -- pantalla entera
hl.bind(M .. " + SHIFT + E", hl.dsp.exec_cmd(captura .. " editar")) -- zona + pintar/tapar (satty)
hl.bind(M .. " + SHIFT + T", hl.dsp.exec_cmd(captura .. " texto"))  -- copiar el texto de una zona (OCR)
hl.bind(M .. " + SHIFT + P", hl.dsp.exec_cmd(captura .. " color"))  -- cuentagotas

-- ratón: SUPER + arrastrar = mover, SUPER + botón derecho = redimensionar
hl.bind(M .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(M .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- teclas multimedia
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause",       hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",        hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- brillo de la pantalla (portátiles; brightnessctl), con el aviso en pantalla del shell
local brillo = "'" .. repo .. "/scripts/brillo.sh'"
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(brillo .. " 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(brillo .. " 5%-"), { locked = true, repeating = true })

-- ── al final: lo que local.lua quiera añadir o cambiar (atajos, reglas…) ──
if type(user.extra) == "function" then user.extra(hl) end
