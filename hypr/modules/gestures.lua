-- Trackpad gestures (1:1 gestures handled by Hyprland).

local wm = require("modules.window_manager")

-- Activate a shortcut of the shell. There is no key press behind a gesture, so the dispatcher is told
-- explicitly that it is "activated"; if this Hyprland does not accept that argument, the plain form is used.
local function shell_shortcut(name)
    local full = "highsierra:" .. name
    local ok, dispatcher = pcall(hl.dsp.global, full, true)
    if not ok or not dispatcher then
        dispatcher = hl.dsp.global(full)
    end
    hl.dispatch(dispatcher)
end

-- Three fingers left/right: switch Space.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Alt + three fingers: drag the window.
hl.gesture({ fingers = 3, direction = "swipe", mods = "ALT", action = "move" })

-- Super + three fingers: snap left/right, zoom (up), restore size (down).
hl.gesture({ fingers = 3, direction = "left", mods = "SUPER", action = function() wm.snap("left") end })
hl.gesture({ fingers = 3, direction = "right", mods = "SUPER", action = function() wm.snap("right") end })
hl.gesture({ fingers = 3, direction = "up", mods = "SUPER", action = function() wm.zoom() end })
hl.gesture({ fingers = 3, direction = "down", mods = "SUPER", action = function() wm.snap("restore") end })

-- Four-finger pinch out: Show Desktop.
hl.gesture({ fingers = 4, direction = "pinchout", action = function() wm.show_desktop() end })

-- Four fingers up: Mission Control. Four-finger pinch in: Launchpad. (The shell's own
-- shortcuts; there is no key press, so the dispatcher is told explicitly that it is
-- "activated".)
hl.gesture({
    fingers = 4,
    direction = "up",
    action = function() shell_shortcut("mission_control") end,
})
hl.gesture({
    fingers = 4,
    direction = "pinchin",
    action = function() shell_shortcut("launchpad") end,
})
