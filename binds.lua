-- Keybindings. The shortcuts themselves live in keymap.lua; this file maps each
-- shortcut name to an action.

local apps = require("modules.apps")
local keymap = require("modules.keymap")
local wm = require("modules.window_manager")

local STEP = 40 -- pixels moved or resized per key press

-- Shortcuts the shell handles itself (shell/Shortcuts.qml registers them under this app id).
-- Hyprland just hands the key over: "highsierra:<name>". tests/test_contract.py checks that
-- every name used here exists in Shortcuts.qml.
local SHELL_APPID = "highsierra"
local function shell(name)
    return hl.dsp.global(SHELL_APPID .. ":" .. name)
end

local actions = {
    terminal = hl.dsp.exec_cmd(apps.terminal),
    -- Ends the running shell (if there is one) and starts a fresh one, logging to the same file as
    -- at login. Works whether the shell has crashed, hung, or is simply misbehaving.
    -- With hs-shell (the supervisor) it asks that to do it; a shell that does not answer is ended
    -- by force there. `qs kill` gets 3 seconds: a hung shell would never answer it.
    restart_shell = hl.dsp.exec_cmd(string.format(
        "if [ -x %s ]; then exec %s restart; fi; "
            .. "{ timeout 3 qs kill -c highsierra || pkill -x quickshell; } >/dev/null 2>&1; sleep 0.3; "
            .. 'mkdir -p "%s" && exec %s >> "%s/shell.log" 2>&1',
        apps.shell_launcher, apps.shell_launcher, apps.state_dir, apps.shell, apps.state_dir
    )),
    logout = hl.dsp.exec_cmd(
        "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"
    ),

    screenshot_screen = hl.dsp.exec_cmd(apps.screenshot .. " screen"),
    screenshot_area = hl.dsp.exec_cmd(apps.screenshot .. " area"),
    screenshot_window = hl.dsp.exec_cmd(apps.screenshot .. " window"),
    screenshot_screen_alt = hl.dsp.exec_cmd(apps.screenshot .. " screen"),
    screenshot_area_alt = hl.dsp.exec_cmd(apps.screenshot .. " area"),

    close = function() wm.close() end,
    quit_app = function() wm.quit_app() end,
    minimize = function() wm.minimize() end,
    minimize_app = function() wm.minimize_app() end,
    restore_minimized = function() wm.restore_last_minimized() end,
    hide_app = function() wm.hide_app() end,
    show_desktop = function() wm.show_desktop() end,
    zoom = function() wm.zoom() end,
    fullscreen = function() wm.toggle_fullscreen() end,

    switch_app = shell("app_switcher_next"),
    switch_app_back = shell("app_switcher_previous"),
    switch_app_instant = function() wm.switch_app(false) end,
    switch_app_instant_back = function() wm.switch_app(true) end,
    launchpad = shell("launchpad"),
    mission_control = shell("mission_control"),
    notification_center = shell("notification_center"),
    next_window = function() wm.cycle_windows(false) end,
    prev_window = function() wm.cycle_windows(true) end,

    snap_restore = function() wm.snap("restore") end,

    toggle_tiling = function() wm.toggle_tiling() end,
    toggle_split = function() wm.toggle_split() end,

    focus_left = function() wm.focus_direction("left") end,
    focus_right = function() wm.focus_direction("right") end,
    focus_up = function() wm.focus_direction("up") end,
    focus_down = function() wm.focus_direction("down") end,
    move_left = function() wm.nudge("left", STEP) end,
    move_right = function() wm.nudge("right", STEP) end,
    move_up = function() wm.nudge("up", STEP) end,
    move_down = function() wm.nudge("down", STEP) end,
    grow_width = function() wm.resize_by(STEP, 0) end,
    shrink_width = function() wm.resize_by(-STEP, 0) end,
    grow_height = function() wm.resize_by(0, STEP) end,
    shrink_height = function() wm.resize_by(0, -STEP) end,

    space_prev = function() wm.space_step(-1) end,
    space_next = function() wm.space_step(1) end,

    monitor_focus_left = function() wm.focus_monitor("left") end,
    monitor_focus_right = function() wm.focus_monitor("right") end,
    monitor_move_left = function() wm.move_to_monitor("left") end,
    monitor_move_right = function() wm.move_to_monitor("right") end,
}

-- snap_left, snap_top_right, ... all follow the same pattern.
for _, where in ipairs(wm.SNAP_POSITIONS) do
    actions["snap_" .. where] = function() wm.snap(where) end
end

local problems = {}

for name, keys in pairs(keymap) do
    if name == "space_goto_mods" or name == "space_move_mods" then
        -- handled below
    elseif not actions[name] then
        problems[#problems + 1] = "keymap.lua: unknown shortcut name '" .. name .. "'"
    elseif keys then
        hl.bind(keys, actions[name])
    end
end

-- <prefix> + 1..9 switches to a Space; <prefix> + 1..9 with the second prefix moves the window there.
for index = 1, 9 do
    if keymap.space_goto_mods then
        hl.bind(keymap.space_goto_mods .. " + " .. index, function() wm.space_goto(index) end)
    end
    if keymap.space_move_mods then
        hl.bind(keymap.space_move_mods .. " + " .. index, function() wm.move_to_space(index) end)
    end
end

-- The Mission Control (F3) and Launchpad (F4) keys of Apple keyboards.
hl.bind("XF86LaunchA", shell("mission_control"))
hl.bind("XF86LaunchB", shell("launchpad"))

-- Move and resize floating windows with the mouse.
local mainMod = "SUPER"
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Volume and brightness keys. Requires wireplumber (wpctl) and brightnessctl.
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

if #problems > 0 then
    pcall(hl.notification.create, { text = table.concat(problems, "\n"), timeout = 8000, icon = "warning" })
end
