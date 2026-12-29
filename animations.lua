-- Animations. The flags reduce-motion and safe-mode (see flags.lua) turn every
-- animation off; the Settings app will manage them in a later phase.

local flags = require("modules.flags")

local reduce_motion = flags.enabled("reduce-motion") or flags.enabled("safe-mode")

if reduce_motion then
    hl.config({ animations = { enabled = false } })
    return
end

hl.config({ animations = { enabled = true } })

-- Curves
hl.curve("hsEase", { type = "bezier", points = { { 0.25, 0.10 }, { 0.25, 1.00 } } })
hl.curve("hsOut",  { type = "bezier", points = { { 0.22, 1.00 }, { 0.36, 1.00 } } })
hl.curve("hsIn",   { type = "bezier", points = { { 0.42, 0.00 }, { 1.00, 1.00 } } })

-- Speeds are in deciseconds (1 = 100ms).
hl.animation({ leaf = "global",      enabled = true, speed = 3,   bezier = "hsEase" })
hl.animation({ leaf = "windowsIn",   enabled = true, speed = 2.4, bezier = "hsOut", style = "popin 92%" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 1.8, bezier = "hsIn",  style = "popin 92%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.5, bezier = "hsEase" })
hl.animation({ leaf = "fade",        enabled = true, speed = 2.5, bezier = "hsEase" })
hl.animation({ leaf = "layersIn",    enabled = true, speed = 2.4, bezier = "hsOut", style = "fade" })
hl.animation({ leaf = "layersOut",   enabled = true, speed = 1.8, bezier = "hsIn",  style = "fade" })
hl.animation({ leaf = "border",      enabled = true, speed = 2.5, bezier = "hsEase" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 4,   bezier = "hsEase", style = "slide" })
