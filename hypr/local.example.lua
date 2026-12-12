-- ~/.config/hypr/local.lua — settings for THIS machine (not tracked in the repo).
--
-- hypr/hyprland.lua reads it on every reload; the login screen (greeter/instalar.sh) uses
-- monitors, kb_layout, nvidia and env from it too. ./install.sh creates it from this template,
-- guessing your keyboard layout and whether you have an NVIDIA card.
-- Every field is optional: delete what you don't need. A syntax error here is reported in the
-- Hyprland log and the file is ignored, so the desktop still starts.

return {
    -- one entry per monitor, same fields as hl.monitor(). output = "" applies to all of them.
    -- see `hyprctl monitors` for names and modes
    monitors = {
        { output = "", mode = "preferred", position = "auto", scale = 1 },
        -- { output = "DP-1",     mode = "2560x1440@165", position = "0x0",    scale = 1 },
        -- { output = "HDMI-A-1", mode = "1920x1080@60",  position = "2560x0", scale = 1 },
    },

    -- keyboard layout (XKB), e.g. "us", "es", "de", "us,es"
    kb_layout = "us",

    -- NVIDIA proprietary driver: sets LIBVA/GLX/NVD env vars and software cursors
    nvidia = false,

    -- apps opened by Super+Return, Super+E and Super+B (defaults: kitty and your xdg defaults)
    apps = {
        -- terminal = "kitty",
        -- files    = "nautilus",
        -- browser  = "firefox",
    },

    -- extra environment variables
    env = {
        -- QT_QPA_PLATFORMTHEME = "qt6ct",
        -- SSH_AUTH_SOCK        = os.getenv("XDG_RUNTIME_DIR") .. "/ssh-agent.socket",
    },

    -- anything else, run after the main config (extra binds, window rules, overrides…)
    -- extra = function(hl)
    --     hl.bind("SUPER + T", hl.dsp.exec_cmd("kitty"))
    -- end,
}
