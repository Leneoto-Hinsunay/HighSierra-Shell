-- Look and feel. Values here are first estimates of the High Sierra look and are
-- meant to be tuned against reference screenshots (see docs/PHASE2.md).

local flags = require("modules.flags")

hl.config({
    general = {
        -- Floating windows are not gapped on macOS.
        gaps_in  = 0,
        gaps_out = 0,

        -- A 1px hairline around windows; macOS has no coloured focus border.
        border_size = 1,
        col = {
            active_border   = "rgba(0000004d)",
            inactive_border = "rgba(00000033)",
        },

        -- Grab the window edge to resize, like macOS.
        resize_on_border        = true,
        extend_border_grab_area = 6,
        hover_icon_on_border    = true,

        allow_tearing = false,
        layout        = "dwindle",
    },

    decoration = {
        rounding       = 5,
        rounding_power = 2,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        -- Large, soft, offset-downwards shadow; stronger on the focused window.
        shadow = {
            enabled        = true,
            range          = 40,
            render_power   = 3,
            color          = "rgba(00000073)",
            color_inactive = "rgba(00000038)",
            offset         = { 0, 12 },
        },

        -- Moderate blur; menu bar and Dock opt in through layer rules.
        blur = {
            enabled  = true,
            size     = 6,
            passes   = 2,
            vibrancy = 0.17,
            xray     = false,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
        -- Visible only where the shell draws nothing. Deliberately different from the
        -- shell's own fallback gradient so a screenshot shows which layer is missing.
        background_color         = "rgb(15161a)",
    },

    cursor = {
        -- macOS hides the pointer while typing.
        hide_on_key_press = true,
    },

    ecosystem = {
        no_update_news = true,
    },
})

-- Safe mode: drop effects that need a capable GPU and use a software cursor.
-- Enable with: touch ~/.config/highsierra/safe-mode && hyprctl reload
if flags.enabled("safe-mode") then
    hl.config({
        decoration = {
            shadow = { enabled = false },
            blur   = { enabled = false },
        },
        cursor = { no_hardware_cursors = true },
    })
end
