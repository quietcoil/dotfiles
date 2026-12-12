-- ════════════════════════════════════════════════════════════════════════
--  Hyprland — configuration for mi-shell  (Hyprland 0.55+, Lua configuration)
--  Linked to ~/.config/hypr/hyprland.lua (./install.sh)
--  Check without applying:  Hyprland --verify-config -c ~/.config/hypr/hyprland.lua
--
--  What's specific to each machine (monitors, keyboard, NVIDIA, apps) goes in ~/.config/hypr/local.lua,
--  outside the repo. Template and options: hypr/local.example.lua
-- ════════════════════════════════════════════════════════════════════════

-- the repo folder: this file's real path, minus "/hypr/hyprland.lua". Hyprland loads it through the
-- link (~/.config/hypr/hyprland.lua), so the link has to be followed to the repo with readlink -f
local function realpath(p)
    local ok, h = pcall(io.popen, "readlink -f '" .. p:gsub("'", "'\\''") .. "'")
    if not ok or not h then return p end
    local r = h:read("*l"); h:close()
    return (r and r ~= "") and r or p
end
local repo = realpath(debug.getinfo(1, "S").source:sub(2)):match("^(.*)/hypr/[^/]+$") or "."

-- this machine's settings (none: defaults; a broken file is reported and ignored)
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
local ui       = qs .. " ipc call ui "          -- the shell's panels
local terminal = apps.terminal or "kitty"
local files    = apps.files    or "xdg-open " .. os.getenv("HOME")     -- the default file manager
local browser  = apps.browser  or "xdg-open https://"                  -- the default browser
local screenshot = "'" .. repo .. "/scripts/screenshot.sh'"

-- ── monitors ──────────────────────────────────────────────────────────────
for _, m in ipairs(user.monitors or { { output = "", mode = "preferred", position = "auto", scale = 1 } }) do
    hl.monitor(m)
end

-- ── themes: only the installed ones (./install.sh lets you choose; otherwise yours stay) ──
local home = os.getenv("HOME")
local function exists(p) local f = io.open(p, "r"); if f then f:close(); return true end; return false end
local function installed(kind, name)     -- in your folder or the system one
    local d = os.getenv("XDG_DATA_HOME") or (home .. "/.local/share")
    return exists(d .. "/" .. kind .. "/" .. name .. "/index.theme") or exists("/usr/share/" .. kind .. "/" .. name .. "/index.theme")
end
local cursor   = installed("icons", "Simp1e-Adw-Dark") and "Simp1e-Adw-Dark" or nil
local gtkTheme = installed("themes", "MiShell")
local icons    = installed("icons", "YAMIS-Nothing")

-- ── environment (Wayland; NVIDIA if local.lua asks for it) ──────────────────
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
    hl.config({ cursor = { no_hardware_cursors = 1 } })   -- avoids the invisible cursor
end
for k, v in pairs(user.env or {}) do hl.env(k, v) end

-- ── autostart ─────────────────────────────────────────────────────────────
hl.on("hyprland.start", function()
    hl.exec_cmd(qs)                                                  -- bar, dock, panels, notifications
    hl.exec_cmd("systemctl --user start hyprpolkitagent")            -- password prompts (polkit)
    hl.exec_cmd("hypridle")                                          -- lock / screen off when idle (hypridle.conf)
    hl.exec_cmd("wl-clip-persist --clipboard regular")               -- copied text survives closing the app
    hl.exec_cmd("wl-paste --type text  --watch cliphist store")      -- clipboard history
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    if cursor then hl.exec_cmd("hyprctl setcursor " .. cursor .. " 24") end
    -- GTK apps in the MiShell theme (scripts/gtk-theme.sh); KDE may change it when its session starts
    if gtkTheme then
        hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme MiShell")
        hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme prefer-dark")
    end
    if icons then hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme YAMIS-Nothing") end
end)

-- ── look: square, thin borders, soft transparency ─────────────────────────
hl.config({
    general = {
        gaps_in     = 4,
        gaps_out    = 8,
        border_size = 1,
        col = {
            active_border   = "rgba(d71921ff)",     -- EVA/Nothing red: the active window
            inactive_border = "rgba(2a2a2aff)",
        },
        resize_on_border = true,
        allow_tearing    = true,                    -- only for windows with immediate (games): less latency
        layout           = "dwindle",
    },
    decoration = {
        rounding         = 0,                       -- square windows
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
        allow_session_lock_restore = true,          -- if the shell crashes while locked, it can be relaunched
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})

-- ── animations: smooth, no bounces (~250 ms) ──────────────────────────────
hl.curve("easeOut", { type = "bezier", points = { {0.16, 1},  {0.3, 1}  } })   -- slows down on arrival
hl.curve("easeIn",  { type = "bezier", points = { {0.7, 0},   {0.84, 0} } })   -- speeds up when leaving
hl.curve("linear",  { type = "bezier", points = { {0, 0},     {1, 1}    } })

hl.animation({ leaf = "global",      enabled = true, speed = 4,   bezier = "easeOut" })
hl.animation({ leaf = "windowsIn",   enabled = true, speed = 3,   bezier = "easeOut",  style = "popin 92%" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 2,   bezier = "easeIn", style = "popin 92%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3,   bezier = "easeOut" })
hl.animation({ leaf = "border",      enabled = true, speed = 3,   bezier = "linear" })
hl.animation({ leaf = "fade",        enabled = true, speed = 3,   bezier = "easeOut" })
hl.animation({ leaf = "layers",      enabled = true, speed = 3,   bezier = "easeOut",  style = "fade" })
hl.animation({ leaf = "layersIn",    enabled = true, speed = 2,   bezier = "easeOut" })    -- panels: come in within ~200 ms
hl.animation({ leaf = "layersOut",   enabled = true, speed = 1.5, bezier = "easeIn" })   -- and leave within ~150 ms
hl.animation({ leaf = "workspaces",  enabled = true, speed = 3,   bezier = "easeOut",  style = "slide" })

-- ── shell layers: blur behind the bar and the panels ──────────────────────
hl.layer_rule({
    name = "mi-shell-blur",
    match = { namespace = "^mi-shell-(bar|dock|chat|notes|control|launcher|notifications|tab|calendar|music|code|nowplaying|osd|overview|help|settings)$" },
    blur = true,
    ignore_alpha = 0.3,
})
-- each panel comes in from where it lives: side ones from their edge, bar ones downward,
-- central ones with a short "pop". (Hyprland animates the whole layer: zero cost for the shell.)
hl.layer_rule({ name = "anim-right",     match = { namespace = "^mi-shell-notes$" },                         animation = "slide right" })
hl.layer_rule({ name = "anim-left",      match = { namespace = "^mi-shell-(chat|code)$" },                    animation = "slide left" })
hl.layer_rule({ name = "anim-bar",       match = { namespace = "^mi-shell-(control|music|calendar)$" },       animation = "slide top" })
hl.layer_rule({ name = "anim-center",    match = { namespace = "^mi-shell-(launcher|help|settings)$" },       animation = "popin 94%" })
hl.layer_rule({ name = "anim-osd",       match = { namespace = "^mi-shell-osd$" },                           animation = "slide bottom" })
hl.layer_rule({     -- these panels animate themselves: no Hyprland animation on top
    name = "mi-shell-no-anim",
    match = { namespace = "^mi-shell-(wallpaper|overview|dock)$" },
    no_anim = true,
})

-- ── window rules ──────────────────────────────────────────────────────────
hl.window_rule({    -- audio mixer (the control center's AUDIO button): floating
    name  = "floating",
    match = { class = "^org.pulseaudio.pavucontrol$" },
    float = true,
    size = "900 560",
})
hl.window_rule({    -- dev workspace (Super+D): what the CODE bar opens (class code-…) and VS Code
    name  = "dev-workspace",
    match = { class = "^(code-.*|[Cc]ode)$" },
    workspace = "5",
})
hl.window_rule({    -- Steam and games: workspace 4
    name  = "steam-games",
    match = { class = "^(steam|steam_app_.*)$" },
    workspace = "4 silent",
})
hl.window_rule({    -- games fullscreen with no transparency
    name  = "opaque-games",
    match = { class = "^steam_app_.*$" },
    opaque = true,
    fullscreen = true,
    immediate = true,       -- tearing allowed: a frame goes out as soon as it's ready (less input lag)
})
hl.window_rule({    -- file picker (Open / Save in browsers, VS Code…): floating and centered
    name  = "file-picker",
    match = { class = "^xdg-desktop-portal-gtk$" },
    float = true,
    center = true,
    size = "1000 640",
})
hl.window_rule({    -- Picture in Picture video: floating and visible on every workspace (English and Spanish titles)
    name  = "pip",
    match = { title = "^(Picture[ -]in[ -][Pp]icture|Imagen en imagen)$" },
    float = true,
    pin = true,
    keep_aspect_ratio = true,
})
hl.window_rule({    -- Steam's small windows (friends, settings), English and Spanish titles: floating
    name  = "steam-floating",
    match = { class = "^steam$", title = "^(Friends List|Lista de amigos|Steam Settings|Parámetros de Steam)$" },
    float = true,
})

-- ════════════════════════════════════════════════════════════════════════
--  SHORTCUTS   (SUPER = the Windows key)
-- ════════════════════════════════════════════════════════════════════════
local M = "SUPER"

-- apps
hl.bind(M .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(M .. " + Q",      hl.dsp.exec_cmd(terminal))
hl.bind(M .. " + E",      hl.dsp.exec_cmd(files))
hl.bind(M .. " + B",      hl.dsp.exec_cmd(browser))

-- the shell (mi-shell)
hl.bind(M .. " + R",      hl.dsp.exec_cmd(ui .. "launcher"))
hl.bind(M .. " + A",      hl.dsp.exec_cmd(ui .. "chat"))
hl.bind(M .. " + N",      hl.dsp.exec_cmd(ui .. "notes"))
hl.bind(M .. " + Tab",    hl.dsp.exec_cmd(ui .. "overview"))                      -- windows of workspaces 1-9
hl.bind(M .. " + D",      hl.dsp.exec_cmd(ui .. "code"))                          -- dev workspace (5) + projects bar
hl.bind(M .. " + SHIFT + D", hl.dsp.window.move({ workspace = 5 }))              -- move the window to the dev workspace
hl.bind(M .. " + Escape", hl.dsp.exec_cmd(ui .. "control"))
hl.bind(M .. " + H",      hl.dsp.exec_cmd(ui .. "help"))                          -- shortcut cheat sheet (H for help)
hl.bind(M .. " + F1",     hl.dsp.exec_cmd(ui .. "help"))                          -- the same (on some keyboards F1 needs Fn)
hl.bind(M .. " + I",      hl.dsp.exec_cmd(ui .. "settings"))                      -- shell settings
hl.bind(M .. " + SHIFT + R", hl.dsp.exec_cmd(ui .. "record"))                     -- record the screen (again = stop)
hl.bind(M .. " + SHIFT + G", hl.dsp.exec_cmd("qs -c mi-shell ipc call toggle game"))  -- game mode
hl.bind(M .. " + L",      hl.dsp.exec_cmd(ui .. "lock"))                          -- mi-shell's lock screen
hl.bind(M .. " + W",      hl.dsp.exec_cmd(qs .. " ipc call wallpaper toggle"))   -- normal wallpaper ⇄ ASCII

-- windows
hl.bind(M .. " + C",         hl.dsp.window.close())
hl.bind(M .. " + SHIFT + C", hl.dsp.exec_cmd("'" .. repo .. "/scripts/kill-app.sh'"))  -- fully quit the app (SIGTERM, then SIGKILL if it doesn't respond)
hl.bind(M .. " + V",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(M .. " + F",         hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind(M .. " + M",         hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(M .. " + J",         hl.dsp.layout("togglesplit"))
hl.bind(M .. " + P",         hl.dsp.window.pseudo())

-- agents: group windows into tabs (several terminals in the same slot)
hl.bind(M .. " + G",         hl.dsp.group.toggle())
hl.bind(M .. " + comma",     hl.dsp.group.prev())
hl.bind(M .. " + period",    hl.dsp.group.next())

-- move the focus / the window with the arrows
for _, d in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(M .. " + " .. d,           hl.dsp.focus({ direction = d }))
    hl.bind(M .. " + SHIFT + " .. d,   hl.dsp.window.move({ direction = d }))
end

-- workspaces 1-9 (SHIFT = take the window along)
for i = 1, 9 do
    hl.bind(M .. " + " .. i,           hl.dsp.focus({ workspace = i }))
    hl.bind(M .. " + SHIFT + " .. i,   hl.dsp.window.move({ workspace = i }))
end
hl.bind(M .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(M .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- screenshots, like on Windows (scripts/screenshot.sh: grim + slurp)
hl.bind(M .. " + SHIFT + S", hl.dsp.exec_cmd(screenshot .. " region"))  -- select a region
hl.bind("Print",             hl.dsp.exec_cmd(screenshot))                -- full screen
hl.bind(M .. " + SHIFT + E", hl.dsp.exec_cmd(screenshot .. " edit"))    -- region + draw/blur (satty)
hl.bind(M .. " + SHIFT + T", hl.dsp.exec_cmd(screenshot .. " text"))    -- copy the text in a region (OCR)
hl.bind(M .. " + SHIFT + P", hl.dsp.exec_cmd(screenshot .. " color"))   -- color picker

-- mouse: SUPER + drag = move, SUPER + right button = resize
hl.bind(M .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(M .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- media keys
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause",       hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",        hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- screen brightness (laptops; brightnessctl), with the shell's on-screen display
local brightness = "'" .. repo .. "/scripts/brightness.sh'"
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(brightness .. " 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(brightness .. " 5%-"), { locked = true, repeating = true })

-- ── last: whatever local.lua wants to add or change (shortcuts, rules…) ──
if type(user.extra) == "function" then user.extra(hl) end
