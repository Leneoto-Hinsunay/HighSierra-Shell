-- SPIKE 1: macOS-style title bars with traffic lights on the left, via hyprbars.
--
-- Prerequisites (run yourself, inside a Hyprland session):
--   hyprpm update
--   hyprpm add https://github.com/hyprwm/hyprland-plugins
--   hyprpm enable hyprbars
--   hyprpm reload -n
-- Then load this file without touching your main config:
--   hyprctl eval 'dofile("/ABSOLUTE/PATH/TO/scripts/spikes/01-hyprbars.lua")'
--
-- What to observe: do the buttons sit on the left; in which order do they appear;
-- does `hyprctl eval` print an error for any option (the "col.text" nesting below is a guess);
-- do the three actions affect the window that was clicked; do apps with their own
-- title bar (GTK4/libadwaita) get a second bar.

if not hl.plugin or not hl.plugin.hyprbars then
    error("hyprbars is not loaded. Run: hyprpm enable hyprbars && hyprpm reload -n")
end

hl.config({
    plugin = {
        hyprbars = {
            bar_height            = 22,
            bar_color             = "rgb(e4e2e4)",
            bar_title_enabled     = true,
            bar_text_font         = "Inter",
            bar_text_size         = 12,
            bar_text_align        = "center",
            bar_buttons_alignment = "left",
            bar_part_of_window    = true,
            bar_padding           = 8,
            bar_button_padding    = 8,
            icon_on_hover         = true,
            col                   = { text = "rgb(4d4d4d)" },
            on_double_click       = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
        },
    },
})

-- Close
hl.plugin.hyprbars.add_button({
    bg_color = "rgb(fc615d)",
    fg_color = "rgb(7a1f1c)",
    size     = 12,
    icon     = "x",
    action   = "hyprctl dispatch 'hl.dsp.window.close()'",
})

-- Minimize (special workspace; see spike 2)
hl.plugin.hyprbars.add_button({
    bg_color = "rgb(fdbc40)",
    fg_color = "rgb(7a5a14)",
    size     = 12,
    icon     = "-",
    action   = [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:minimized", follow = false })']],
})

-- Zoom (maximize inside the work area, keeping the shell visible)
hl.plugin.hyprbars.add_button({
    bg_color = "rgb(34c84a)",
    fg_color = "rgb(14561f)",
    size     = 12,
    icon     = "+",
    action   = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
})
