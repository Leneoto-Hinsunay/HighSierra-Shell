-- SPIKE 2a: does Hyprland 0.57 emit "window.minimize" when a client asks to minimize,
-- and can we honour it with a special workspace?
--
-- Load without touching your main config:
--   hyprctl eval 'dofile("/ABSOLUTE/PATH/TO/scripts/spikes/02-minimize-events.lua")'
-- Then trigger a minimize request:
--   * the "toggle minimized" button in 02-toplevel-probe.qml (wlr-foreign-toplevel path).
--     Per the 0.57.2 source this is the path that emits "window.minimize".
--   * also press the minimize button of a client-side-decorated app (e.g. a GTK4 app).
--     Per the source, xdg_toplevel.set_minimized is received but dropped, so nothing
--     should happen; confirming that is part of this spike.
-- A notification shows each request. To clean up: hyprctl reload

local MINIMIZED = "special:minimized"

hl.on("window.minimize", function(w, minimize)
    hl.notification.create({
        text    = (minimize and "minimize requested: " or "unminimize requested: ") .. (w.title or "?"),
        timeout = 3000,
        icon    = "ok",
    })

    if minimize then
        hl.dispatch(hl.dsp.window.move({ window = w, workspace = MINIMIZED, follow = false }))
    else
        local ws = hl.get_active_workspace()
        if ws and ws.id then
            hl.dispatch(hl.dsp.window.move({ window = w, workspace = tostring(ws.id), follow = false }))
        end
    end
end)
