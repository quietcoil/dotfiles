-- Minimal Hyprland for the login screen (greetd starts it as the "greeter" user).
-- Installed to /etc/greetd/mi-shell/hyprland.lua by greeter/install.sh.
-- It only shows greeter/shell.qml; when you log in, Quickshell exits and this Hyprland closes behind it.
-- Monitors, keyboard and NVIDIA: those of your ~/.config/hypr/local.lua (install.sh copies it next to this).
-- Check:  Hyprland --verify-config -c greeter/hyprland.lua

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
    hl.config({ cursor = { no_hardware_cursors = 1 } })   -- avoids the invisible cursor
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
