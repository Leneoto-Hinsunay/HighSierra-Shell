-- HighSierra-Shell: Hyprland entry point.
-- Requires Hyprland >= 0.57 (Lua configuration only; hyprlang .conf is no longer read).
-- Modules live in ./modules and are resolved relative to this file's directory.

-- A module that fails (a typo after an edit, say) must not stop the ones after it: Hyprland
-- aborts the whole file at the first error, which would leave no key bindings at all. Each step is
-- run protected; failures are collected and shown once in a notification at the end.
local failures = {}

local function protected(label, fn)
    local ok, err = pcall(fn)
    if not ok then
        failures[#failures + 1] = label .. ": " .. tostring(err)
    end
end

local modules = {
    "modules.env",
    "modules.monitors",
    "modules.looknfeel",
    "modules.animations",
    "modules.input",
    "modules.rules",
    "modules.binds",
    "modules.gestures",
    "modules.autostart",
}

for _, name in ipairs(modules) do
    protected(name, function()
        require(name)
    end)
end

-- Window behaviour: react to compositor events (minimize requests, focus history).
protected("modules.window_manager", function()
    require("modules.window_manager").setup()
end)

-- Title bars: a no-op until the optional hyprbars plugin has been loaded.
protected("modules.titlebars", function()
    require("modules.titlebars").setup()
end)

if #failures > 0 then
    -- The notification is protected too: reporting a problem must not cause another one.
    pcall(hl.notification.create, {
        text = "HighSierra-Shell: " .. #failures .. " module(s) failed to load:\n" .. table.concat(failures, "\n"),
        timeout = 15000,
        icon = "warning",
    })
end
