-- WindowManager: window behaviour that has to run inside the compositor.
--
-- Every function takes an optional window as its last argument: a Window object,
-- a window selector string such as "address:0x55d1...", or nil for the active window.
-- Shortcuts, title-bar buttons and the shell all call into this module, so
-- there is exactly one implementation of each behaviour.
--
-- State (saved geometry, where minimized windows came from) lives in this Lua
-- state and is lost on `hyprctl reload`; windows then fall back to the active
-- workspace when restored.

local M = {}

local MINIMIZED = "special:minimized" -- windows minimized to the Dock
local HIDDEN = "special:hidden"       -- windows of a hidden application
local DESKTOP = "special:desktop"     -- windows moved aside by "Show Desktop"

local TOLERANCE = 2 -- pixels of slack when comparing window geometry
local MAX_RECENT_APPS = 64 -- how many application classes the "recently used" list remembers

local origin = {}        -- stable_id -> workspace id the window had before it was put away
local zoom_state = {}    -- stable_id -> { restore = box, zoomed = box }
local snap_state = {}    -- stable_id -> box before the first snap
local fullscreen_from = {} -- stable_id -> workspace id before entering a fullscreen Space
local desktop_marks = {} -- stable_id -> true for windows moved by "Show Desktop"
local recent_apps = {}   -- application classes, most recently used first
local minimize_stack = {} -- stable_ids of minimized windows, oldest first

-- ---------------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------------

local function round(value)
    return math.floor(value + 0.5)
end

local function resolve(selector)
    if selector == nil then
        return hl.get_active_window()
    end
    local kind = type(selector)
    if kind == "string" or kind == "number" then
        return hl.get_window(selector)
    end
    return selector
end

local function in_special(window)
    return window.workspace ~= nil and window.workspace.special
end

local function geometry(window)
    return { x = window.at.x, y = window.at.y, w = window.size.x, h = window.size.y }
end

local function same_box(a, b)
    return math.abs(a.x - b.x) <= TOLERANCE
        and math.abs(a.y - b.y) <= TOLERANCE
        and math.abs(a.w - b.w) <= TOLERANCE
        and math.abs(a.h - b.h) <= TOLERANCE
end

-- Usable area of the window's monitor in layout coordinates: the monitor minus the
-- area reserved by the menu bar and Dock. Monitor sizes are reported in pixels.
local function work_area(window)
    local monitor = window.monitor or hl.get_active_monitor()
    local scale = monitor.scale or 1
    local reserved = monitor.reserved or {}
    local top, right = reserved.top or 0, reserved.right or 0
    local bottom, left = reserved.bottom or 0, reserved.left or 0
    return {
        x = monitor.x + left,
        y = monitor.y + top,
        w = monitor.width / scale - left - right,
        h = monitor.height / scale - top - bottom,
    }
end

local function place(window, box)
    hl.dispatch(hl.dsp.window.resize({ window = window, x = round(box.w), y = round(box.h) }))
    hl.dispatch(hl.dsp.window.move({ window = window, x = round(box.x), y = round(box.y) }))
end

local function ensure_floating(window)
    if not window.floating then
        hl.dispatch(hl.dsp.window.float({ window = window, action = "enable" }))
    end
end

-- Hyprland's own maximize/fullscreen modes: 0 none, 1 maximized, 2 fullscreen.
local function leave_fullscreen(window)
    local mode = window.fullscreen
    if mode and mode ~= 0 then
        hl.dispatch(hl.dsp.window.fullscreen({
            window = window,
            mode = mode == 1 and "maximized" or "fullscreen",
            action = "unset",
        }))
    end
end

local function stack_remove(id)
    for index = #minimize_stack, 1, -1 do
        if minimize_stack[index] == id then
            table.remove(minimize_stack, index)
        end
    end
end

local function forget(id)
    stack_remove(id)
    origin[id] = nil
    zoom_state[id] = nil
    snap_state[id] = nil
    fullscreen_from[id] = nil
    desktop_marks[id] = nil
end

local function windows_of_class(class)
    local list = {}
    for _, window in ipairs(hl.get_windows()) do
        if window.mapped and window.class == class then
            list[#list + 1] = window
        end
    end
    table.sort(list, function(a, b)
        return a.stable_id < b.stable_id
    end)
    return list
end

local function focus(window)
    hl.dispatch(hl.dsp.focus({ window = window }))
end

-- ---------------------------------------------------------------------------------
-- Close and quit
-- ---------------------------------------------------------------------------------

function M.close(selector)
    local window = resolve(selector)
    if window then
        hl.dispatch(hl.dsp.window.close({ window = window }))
    end
end

-- Ask every window of the application to close. The application decides whether
-- that quits it; nothing is killed.
function M.quit_app(selector)
    local window = resolve(selector)
    if not window then
        return
    end
    for _, other in ipairs(windows_of_class(window.class)) do
        hl.dispatch(hl.dsp.window.close({ window = other }))
    end
end

-- ---------------------------------------------------------------------------------
-- Zoom and snapping
-- ---------------------------------------------------------------------------------

-- Zoom toggles between the current size and the whole work area. The previous
-- geometry is stored explicitly because Hyprland's own maximize re-centres the
-- window when it is switched off.
function M.zoom(selector)
    local window = resolve(selector)
    if not window or not window.mapped then
        return
    end
    local id = window.stable_id

    leave_fullscreen(window)
    ensure_floating(window)

    local current = geometry(window)
    local state = zoom_state[id]
    if state and same_box(current, state.zoomed) then
        zoom_state[id] = nil
        place(window, state.restore)
        return
    end

    local target = work_area(window)
    snap_state[id] = nil
    place(window, target)

    -- Remember what the window actually ended up with: it may refuse the full size.
    local after = geometry(window)
    if same_box(after, current) then
        after = target
    end
    zoom_state[id] = { restore = current, zoomed = after }
end

local function snap_box(area, where, current)
    local half_w, half_h = area.w / 2, area.h / 2
    local boxes = {
        left = { x = area.x, y = area.y, w = half_w, h = area.h },
        right = { x = area.x + half_w, y = area.y, w = half_w, h = area.h },
        top = { x = area.x, y = area.y, w = area.w, h = half_h },
        bottom = { x = area.x, y = area.y + half_h, w = area.w, h = half_h },
        top_left = { x = area.x, y = area.y, w = half_w, h = half_h },
        top_right = { x = area.x + half_w, y = area.y, w = half_w, h = half_h },
        bottom_left = { x = area.x, y = area.y + half_h, w = half_w, h = half_h },
        bottom_right = { x = area.x + half_w, y = area.y + half_h, w = half_w, h = half_h },
        center = {
            x = area.x + (area.w - current.w) / 2,
            y = area.y + (area.h - current.h) / 2,
            w = current.w,
            h = current.h,
        },
    }
    return boxes[where]
end

M.SNAP_POSITIONS = {
    "left", "right", "top", "bottom",
    "top_left", "top_right", "bottom_left", "bottom_right", "center",
}

-- Move the window back to the geometry it had before it was snapped or zoomed.
function M.restore_size(selector)
    local window = resolve(selector)
    if not window or not window.mapped then
        return
    end
    local id = window.stable_id
    local box = snap_state[id] or (zoom_state[id] and zoom_state[id].restore)
    snap_state[id] = nil
    zoom_state[id] = nil
    if box then
        ensure_floating(window)
        place(window, box)
    end
end

-- where: one of M.SNAP_POSITIONS, or "restore".
function M.snap(where, selector)
    if where == "restore" then
        return M.restore_size(selector)
    end

    local window = resolve(selector)
    if not window or not window.mapped then
        return
    end
    local id = window.stable_id

    leave_fullscreen(window)
    ensure_floating(window)

    local current = geometry(window)
    local box = snap_box(work_area(window), where, current)
    if not box then
        return
    end

    if not snap_state[id] then
        snap_state[id] = zoom_state[id] and zoom_state[id].restore or current
    end
    zoom_state[id] = nil
    place(window, box)
end

-- ---------------------------------------------------------------------------------
-- Floating, tiling, keyboard move and resize
-- ---------------------------------------------------------------------------------

function M.toggle_tiling(selector)
    local window = resolve(selector)
    if window then
        hl.dispatch(hl.dsp.window.float({ window = window, action = "toggle" }))
    end
end

function M.toggle_split()
    hl.dispatch(hl.dsp.layout("togglesplit"))
end

function M.focus_direction(direction)
    hl.dispatch(hl.dsp.focus({ direction = direction }))
end

-- Floating windows move by `step` pixels; tiled windows swap with their neighbour.
function M.nudge(direction, step, selector)
    local window = resolve(selector)
    if not window then
        return
    end
    if window.floating then
        local dx = direction == "left" and -step or direction == "right" and step or 0
        local dy = direction == "up" and -step or direction == "down" and step or 0
        hl.dispatch(hl.dsp.window.move({ window = window, x = dx, y = dy, relative = true }))
    else
        hl.dispatch(hl.dsp.window.swap({ window = window, direction = direction }))
    end
end

function M.resize_by(dx, dy, selector)
    local window = resolve(selector)
    if window then
        hl.dispatch(hl.dsp.window.resize({ window = window, x = dx, y = dy, relative = true }))
    end
end

-- ---------------------------------------------------------------------------------
-- Minimize, hide, Show Desktop
-- ---------------------------------------------------------------------------------

local function put_away(window, special)
    if not window.workspace or window.workspace.special then
        return false
    end
    origin[window.stable_id] = window.workspace.id
    if special == MINIMIZED then
        stack_remove(window.stable_id)
        minimize_stack[#minimize_stack + 1] = window.stable_id
    end
    leave_fullscreen(window)
    hl.dispatch(hl.dsp.window.move({ window = window, workspace = special, follow = false }))
    return true
end

-- Bring a window back from a special workspace to where it came from, or to the
-- active workspace when that is unknown.
local function bring_back(window)
    local id = window.stable_id
    local target = origin[id]
    origin[id] = nil
    desktop_marks[id] = nil
    stack_remove(id)
    if not target then
        local active = hl.get_active_workspace()
        target = active and active.id
    end
    if target then
        hl.dispatch(hl.dsp.window.move({ window = window, workspace = tostring(target), follow = false }))
    end
end

function M.minimize(selector)
    local window = resolve(selector)
    if window and window.mapped then
        put_away(window, MINIMIZED)
    end
end

-- Restore a minimized (or hidden) window and give it focus.
function M.restore(selector)
    local window = resolve(selector)
    if not window then
        return
    end
    if in_special(window) then
        bring_back(window)
    end
    focus(window)
end

-- Restore the window that was minimized most recently (there is no Dock yet to click).
function M.restore_last_minimized()
    local present = {}
    for _, window in ipairs(M.minimized()) do
        present[window.stable_id] = window
    end
    for index = #minimize_stack, 1, -1 do
        local window = present[minimize_stack[index]]
        if window then
            return M.restore(window)
        end
    end
    -- Windows minimized before the last config reload are not in the stack.
    local any = M.minimized()[1]
    if any then
        M.restore(any)
    end
end

function M.minimize_app(selector)
    local window = resolve(selector)
    if not window then
        return
    end
    for _, other in ipairs(windows_of_class(window.class)) do
        put_away(other, MINIMIZED)
    end
end

function M.hide_app(selector)
    local window = resolve(selector)
    if not window then
        return
    end
    for _, other in ipairs(windows_of_class(window.class)) do
        put_away(other, HIDDEN)
    end
end

-- Show an application that was hidden and focus its most recent window.
function M.unhide_app(class)
    local last
    for _, window in ipairs(windows_of_class(class)) do
        if window.workspace and window.workspace.name == HIDDEN then
            bring_back(window)
            last = window
        end
    end
    if last then
        focus(last)
    end
end

-- Windows currently minimized to the Dock.
function M.minimized()
    local ok, list = pcall(hl.get_workspace_windows, MINIMIZED)
    return ok and list or {}
end

-- Show Desktop: move every window of the active workspace aside; call again to
-- bring them back.
function M.show_desktop()
    local workspace = hl.get_active_workspace()
    if not workspace or workspace.special then
        return
    end

    local restored = false
    local ok, aside = pcall(hl.get_workspace_windows, DESKTOP)
    for _, window in ipairs(ok and aside or {}) do
        if desktop_marks[window.stable_id] and origin[window.stable_id] == workspace.id then
            bring_back(window)
            restored = true
        end
    end
    if restored then
        return
    end

    for _, window in ipairs(hl.get_workspace_windows(tostring(workspace.id))) do
        if window.mapped and put_away(window, DESKTOP) then
            desktop_marks[window.stable_id] = true
        end
    end
end

-- ---------------------------------------------------------------------------------
-- Fullscreen in its own Space
-- ---------------------------------------------------------------------------------

function M.toggle_fullscreen(selector)
    local window = resolve(selector)
    if not window or not window.mapped then
        return
    end
    local id = window.stable_id

    if window.fullscreen == 2 then
        hl.dispatch(hl.dsp.window.fullscreen({ window = window, mode = "fullscreen", action = "unset" }))
        local back = fullscreen_from[id]
        fullscreen_from[id] = nil
        if back then
            hl.dispatch(hl.dsp.window.move({ window = window, workspace = tostring(back), follow = true }))
        end
        return
    end

    leave_fullscreen(window)
    local workspace = window.workspace
    if workspace and not workspace.special and workspace.windows > 1 then
        fullscreen_from[id] = workspace.id
        hl.dispatch(hl.dsp.window.move({ window = window, workspace = "empty", follow = true }))
    end
    hl.dispatch(hl.dsp.window.fullscreen({ window = window, mode = "fullscreen", action = "set" }))
end

-- ---------------------------------------------------------------------------------
-- Applications and window switching
-- ---------------------------------------------------------------------------------

local function touch_app(class)
    if not class or class == "" then
        return
    end
    for index, known in ipairs(recent_apps) do
        if known == class then
            table.remove(recent_apps, index)
            break
        end
    end
    table.insert(recent_apps, 1, class)
    -- Applications seen long ago are of no use: keep the list short (a session can run for weeks
    -- and see many short-lived window classes).
    for index = #recent_apps, MAX_RECENT_APPS + 1, -1 do
        recent_apps[index] = nil
    end
end

-- Running applications, most recently used first.
function M.running_apps()
    local present = {}
    for _, window in ipairs(hl.get_windows()) do
        if window.mapped then
            present[window.class] = true
        end
    end
    local ordered = {}
    for _, class in ipairs(recent_apps) do
        if present[class] then
            ordered[#ordered + 1] = class
            present[class] = nil
        end
    end
    local rest = {}
    for class in pairs(present) do
        rest[#rest + 1] = class
    end
    table.sort(rest)
    for _, class in ipairs(rest) do
        ordered[#ordered + 1] = class
    end
    return ordered
end

-- Focus an application: unhide it, then focus a visible window; if every window
-- is minimized, restore the first one.
function M.activate_app(class)
    M.unhide_app(class)
    local fallback
    for _, window in ipairs(windows_of_class(class)) do
        if not in_special(window) then
            return focus(window)
        end
        fallback = fallback or window
    end
    if fallback then
        M.restore(fallback)
    end
end

function M.switch_app(reverse)
    local apps = M.running_apps()
    if #apps < 2 then
        return
    end
    M.activate_app(reverse and apps[#apps] or apps[2])
end

function M.cycle_windows(reverse)
    local active = hl.get_active_window()
    if not active then
        return
    end
    local list = {}
    for _, window in ipairs(windows_of_class(active.class)) do
        if not in_special(window) then
            list[#list + 1] = window
        end
    end
    if #list < 2 then
        return
    end
    for index, window in ipairs(list) do
        if window.stable_id == active.stable_id then
            local step = reverse and -1 or 1
            return focus(list[(index - 1 + step) % #list + 1])
        end
    end
end

-- ---------------------------------------------------------------------------------
-- Spaces and monitors
-- ---------------------------------------------------------------------------------

function M.space_goto(workspace)
    hl.dispatch(hl.dsp.focus({ workspace = tostring(workspace) }))
end

-- Next/previous Space on the current monitor, wrapping around existing ones.
function M.space_step(delta)
    M.space_goto(delta > 0 and "m+1" or "m-1")
end

function M.move_to_space(workspace, selector)
    local window = resolve(selector)
    if window then
        hl.dispatch(hl.dsp.window.move({ window = window, workspace = tostring(workspace), follow = false }))
    end
end

function M.focus_monitor(direction)
    hl.dispatch(hl.dsp.focus({ monitor = direction }))
end

function M.move_to_monitor(direction, selector)
    local window = resolve(selector)
    if window then
        hl.dispatch(hl.dsp.window.move({ window = window, monitor = direction, follow = true }))
    end
end

-- ---------------------------------------------------------------------------------
-- Event wiring
-- ---------------------------------------------------------------------------------

local wired = false

-- Registers the compositor events this module reacts to. Safe to call twice.
function M.setup()
    if wired then
        return
    end
    wired = true

    -- A client asked to minimize or restore itself (wlr-foreign-toplevel, e.g. the Dock).
    hl.on("window.minimize", function(window, minimize)
        if minimize then
            M.minimize(window)
        else
            M.restore(window)
        end
    end)

    hl.on("window.active", function(window)
        if window then
            touch_app(window.class)
        end
    end)

    hl.on("window.close", function(window)
        local ok, id = pcall(function()
            return window.stable_id
        end)
        if ok and id then
            forget(id)
        end
    end)
end

return M
