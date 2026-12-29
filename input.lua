-- Input. macOS conventions: natural scrolling, two-finger click for the
-- secondary button, and click-to-focus.

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        -- 2: pointer focus is detached from keyboard focus; a click moves keyboard focus.
        follow_mouse = 2,
        -- After closing a window, focus the most recently used one.
        focus_on_close = 2,

        sensitivity    = 0,
        natural_scroll = true,

        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            tap_and_drag         = true,
            clickfinger_behavior = true,
            disable_while_typing = true,
        },
    },
})

-- Options set in System Preferences (Keyboard, Mouse & Touchpad). It writes a Lua file that
-- returns a table of Hyprland `input` options; they are applied on top of the defaults above.
-- No file, or a file that does not return a table, changes nothing. Delete the file to go
-- back to the defaults.
local overrides_path = require("modules.flags").dir .. "input-overrides.lua"
local chunk = loadfile(overrides_path)
if chunk then
    local ok, overrides = pcall(chunk)
    if ok and type(overrides) == "table" then
        -- A wrong option name or type in the file must not lose the defaults above.
        pcall(hl.config, { input = overrides })
    end
end
