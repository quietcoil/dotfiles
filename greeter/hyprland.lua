-- Hyprland mínimo para la pantalla de inicio de sesión (lo arranca greetd como usuario "greeter").
-- Instalado en /etc/greetd/mi-shell/hyprland.lua por greeter/instalar.sh.
-- Solo muestra greeter/shell.qml; cuando entras, Quickshell sale y este Hyprland se cierra detrás.
-- Comprobar:  Hyprland --verify-config -c ~/Projects/dotfiles/greeter/hyprland.lua

local dir = "/etc/greetd/mi-shell"

hl.monitor({ output = "", mode = "1920x1080@60", position = "auto", scale = 1 })

hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("XCURSOR_THEME", "Simp1e-Adw-Dark")
hl.env("XCURSOR_SIZE", "24")

hl.on("hyprland.start", function()
    hl.exec_cmd("qs -p " .. dir .. "/shell.qml; hyprctl dispatch 'hl.dsp.exit()'")
end)

hl.config({
    cursor = { no_hardware_cursors = 1 },            -- NVIDIA: evita el cursor invisible
    input = {
        kb_layout = "es",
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
