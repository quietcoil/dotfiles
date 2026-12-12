-- Hyprland mínimo para la pantalla de inicio de sesión (lo arranca greetd como usuario "greeter").
-- Instalado en /etc/greetd/mi-shell/hyprland.lua por greeter/instalar.sh.
-- Solo muestra greeter/shell.qml; cuando entras, Quickshell sale y este Hyprland se cierra detrás.
-- Monitores, teclado y NVIDIA: los de tu ~/.config/hypr/local.lua (instalar.sh lo copia al lado).
-- Comprobar:  Hyprland --verify-config -c greeter/hyprland.lua

local dir = "/etc/greetd/mi-shell"

local user = {}
do
    local f = io.open(dir .. "/local.lua", "r")
    if f then
        f:close()
        local ok, res = pcall(dofile, dir .. "/local.lua")
        if ok and type(res) == "table" then user = res end
    end
end

for _, m in ipairs(user.monitors or { { output = "", mode = "preferred", position = "auto", scale = 1 } }) do
    hl.monitor(m)
end

hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("XCURSOR_THEME", "Simp1e-Adw-Dark")
hl.env("XCURSOR_SIZE", "24")
if user.nvidia then
    hl.env("LIBVA_DRIVER_NAME", "nvidia")
    hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
    hl.config({ cursor = { no_hardware_cursors = 1 } })   -- evita el cursor invisible
end

hl.on("hyprland.start", function()
    hl.exec_cmd("qs -p " .. dir .. "/shell.qml; hyprctl dispatch 'hl.dsp.exit()'")
end)

hl.config({
    input = {
        kb_layout = user.kb_layout or "us",
        numlock_by_default = true,
    },
    animations = { enabled = false },
    misc = {
        force_default_wallpaper  = 0,
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        background_color         = "rgb(000000)",
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})
