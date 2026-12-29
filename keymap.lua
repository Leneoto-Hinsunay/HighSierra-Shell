-- Keyboard shortcuts. This is the one place to customise them.
-- "SUPER" is the Command key. Set an entry to false to disable that shortcut.
-- Shortcuts avoid Ctrl/Alt-only combinations so they do not collide with
-- shortcuts used inside applications (terminals, editors, browsers).
return {
    -- Applications
    terminal = "CTRL + ALT + T",
    logout   = "SUPER + SHIFT + Q",
    -- Starts the shell (menu bar, Dock, ...) again if it has crashed or is stuck. Four keys, so that
    -- it cannot be pressed by accident; nothing else uses it. See docs/PHASE9.md.
    restart_shell = "SUPER + CTRL + ALT + R",

    -- Screenshots (grim + slurp, see scripts/hs-screenshot). Saved to ~/Pictures/Screenshots and
    -- copied to the clipboard. The _alt keys are for keyboards without a Print key.
    screenshot_screen     = "Print",
    screenshot_area       = "SHIFT + Print",
    screenshot_window     = "SUPER + Print",
    screenshot_screen_alt = "SUPER + CTRL + SHIFT + 3",
    screenshot_area_alt   = "SUPER + CTRL + SHIFT + 4",

    -- Windows
    close         = "SUPER + W",
    quit_app      = "SUPER + Q",
    minimize      = "SUPER + M",
    minimize_app  = "SUPER + ALT + M",
    restore_minimized = "SUPER + SHIFT + M",
    hide_app      = "SUPER + H",
    show_desktop  = "SUPER + F11",
    zoom          = "SUPER + Z",
    fullscreen    = "SUPER + CTRL + F",

    -- Application switching. SUPER + Tab opens the on-screen Application Switcher (part of
    -- the shell): keep SUPER held and press Tab again to move on, let go to switch.
    switch_app      = "SUPER + Tab",
    switch_app_back = "SUPER + SHIFT + Tab",
    -- The same without the on-screen switcher: jump straight to the previous application.
    -- Off by default; useful if the shell is not running. (Disable switch_app to use the same keys.)
    switch_app_instant      = false,
    switch_app_instant_back = false,
    next_window     = "SUPER + grave",
    prev_window     = "SUPER + SHIFT + grave",

    -- Launchpad and Mission Control (part of the shell). The F3 and F4 keys of Apple keyboards
    -- (XF86LaunchA, XF86LaunchB) are bound as well, see binds.lua.
    launchpad       = "SUPER + SHIFT + L",
    mission_control = "SUPER + Up",
    notification_center = "SUPER + SHIFT + N",

    -- Snapping, modelled on the popular macOS tiler "Rectangle"
    snap_left         = "SUPER + CTRL + Left",
    snap_right        = "SUPER + CTRL + Right",
    snap_top          = "SUPER + CTRL + Up",
    snap_bottom       = "SUPER + CTRL + Down",
    snap_top_left     = "SUPER + CTRL + U",
    snap_top_right    = "SUPER + CTRL + I",
    snap_bottom_left  = "SUPER + CTRL + J",
    snap_bottom_right = "SUPER + CTRL + K",
    snap_center       = "SUPER + CTRL + C",
    snap_restore      = "SUPER + CTRL + BackSpace",

    -- Tiling (optional; windows float by default)
    toggle_tiling = "SUPER + CTRL + T",
    toggle_split  = "SUPER + CTRL + S",

    -- Keyboard focus, move (swap when tiled) and resize
    focus_left  = "SUPER + ALT + Left",
    focus_right = "SUPER + ALT + Right",
    focus_up    = "SUPER + ALT + Up",
    focus_down  = "SUPER + ALT + Down",
    move_left   = "SUPER + SHIFT + Left",
    move_right  = "SUPER + SHIFT + Right",
    move_up     = "SUPER + SHIFT + Up",
    move_down   = "SUPER + SHIFT + Down",
    grow_width    = "SUPER + CTRL + ALT + Right",
    shrink_width  = "SUPER + CTRL + ALT + Left",
    grow_height   = "SUPER + CTRL + ALT + Down",
    shrink_height = "SUPER + CTRL + ALT + Up",

    -- Spaces (workspaces)
    space_prev = "SUPER + bracketleft",
    space_next = "SUPER + bracketright",
    -- Modifier prefix for the digit shortcuts: <prefix> + 1..9
    space_goto_mods = "SUPER",
    space_move_mods = "SUPER + SHIFT",

    -- Monitors
    monitor_focus_left  = "SUPER + comma",
    monitor_focus_right = "SUPER + period",
    monitor_move_left   = "SUPER + SHIFT + comma",
    monitor_move_right  = "SUPER + SHIFT + period",
}
