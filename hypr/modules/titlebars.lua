-- Window title bars with macOS-style traffic lights, provided by the hyprbars
-- plugin from hyprland-plugins. The plugin is optional: install it with
-- scripts/setup-titlebars.sh. Without it, windows have no title bar and the
-- same actions stay available from the keyboard and gestures.
--
-- hyprbars focuses the clicked window first and then runs a shell command, so the
-- commands below act on the active window.

local M = {}

-- Windows that draw their own title bar (GTK4/libadwaita) would get two bars.
-- Patterns are RE2 regular expressions matched against the window class.
M.no_bar_classes = {
    [[^org\.gnome\.]],
    -- System Preferences draws its own toolbar with traffic lights.
    [[^org\.highsierra\.SystemPreferences$]],
}

local function wm_command(action)
    return string.format([[hyprctl eval 'require("modules.window_manager").%s()']], action)
end

-- Returns true when the plugin is loaded and the bar was configured.
function M.setup()
    if not (hl.plugin and hl.plugin.hyprbars) then
        return false
    end

    hl.config({
        plugin = {
            hyprbars = {
                bar_height = 22,
                bar_color = "rgb(e0dfe0)",
                bar_part_of_window = true,
                bar_precedence_over_border = true,
                bar_title_enabled = true,
                bar_text_font = "Inter",
                bar_text_size = 12,
                bar_text_align = "center",
                bar_buttons_alignment = "left",
                bar_padding = 8,
                bar_button_padding = 8,
                icon_on_hover = true,
                inactive_button_color = "rgb(cfcdcf)",
                col = { text = "rgb(4d4d4d)" },
                on_double_click = wm_command("zoom"),
            },
        },
    })

    -- Buttons are laid out left to right in the order they are added.
    hl.plugin.hyprbars.add_button({
        bg_color = "rgb(fc615d)",
        fg_color = "rgb(7a1f1c)",
        size = 12,
        icon = "x",
        action = wm_command("close"),
    })
    hl.plugin.hyprbars.add_button({
        bg_color = "rgb(fdbc40)",
        fg_color = "rgb(7a5a14)",
        size = 12,
        icon = "-",
        action = wm_command("minimize"),
    })
    hl.plugin.hyprbars.add_button({
        bg_color = "rgb(34c84a)",
        fg_color = "rgb(14561f)",
        size = 12,
        icon = "+",
        action = wm_command("zoom"),
    })

    for index, pattern in ipairs(M.no_bar_classes) do
        hl.window_rule({
            name = "hs-no-titlebar-" .. index,
            match = { class = pattern },
            ["hyprbars:no_bar"] = true,
        })
    end

    return true
end

return M
-- Window title bars with macOS-style traffic lights, provided by the hyprbars
-- plugin from hyprland-plugins. The plugin is optional: install it with
-- scripts/setup-titlebars.sh. Without it, windows have no title bar and the
-- same actions stay available from the keyboard and gestures.
--
-- hyprbars focuses the clicked window first and then runs a shell command, so the
-- commands below act on the active window.

local M = {}

-- Windows that draw their own title bar (GTK4/libadwaita) would get two bars.
-- Patterns are RE2 regular expressions matched against the window class.
M.no_bar_classes = {
    [[^org\.gnome\.]],
    -- System Preferences draws its own toolbar with traffic lights.
    [[^org\.highsierra\.SystemPreferences$]],
}

local function wm_command(action)
    return string.format([[hyprctl eval 'require("modules.window_manager").%s()']], action)
end

-- Returns true when the plugin is loaded and the bar was configured.
function M.setup()
    if not (hl.plugin and hl.plugin.hyprbars) then
        return false
    end

    hl.config({
        plugin = {
            hyprbars = {
                bar_height = 22,
                bar_color = "rgb(e0dfe0)",
                bar_part_of_window = true,
                bar_precedence_over_border = true,
                bar_title_enabled = true,
                bar_text_font = "Inter",
                bar_text_size = 12,
                bar_text_align = "center",
                bar_buttons_alignment = "left",
                bar_padding = 8,
                bar_button_padding = 8,
                icon_on_hover = true,
                inactive_button_color = "rgb(cfcdcf)",
                col = { text = "rgb(4d4d4d)" },
                on_double_click = wm_command("zoom"),
            },
        },
    })

    -- Buttons are laid out left to right in the order they are added.
    hl.plugin.hyprbars.add_button({
        bg_color = "rgb(fc615d)",
        fg_color = "rgb(7a1f1c)",
        size = 12,
        icon = "x",
        action = wm_command("close"),
    })
    hl.plugin.hyprbars.add_button({
        bg_color = "rgb(fdbc40)",
        fg_color = "rgb(7a5a14)",
        size = 12,
        icon = "-",
        action = wm_command("minimize"),
    })
    hl.plugin.hyprbars.add_button({
        bg_color = "rgb(34c84a)",
        fg_color = "rgb(14561f)",
        size = 12,
        icon = "+",
        action = wm_command("zoom"),
    })

    for index, pattern in ipairs(M.no_bar_classes) do
        hl.window_rule({
            name = "hs-no-titlebar-" .. index,
            match = { class = pattern },
            ["hyprbars:no_bar"] = true,
        })
    end

    return true
end

return M
