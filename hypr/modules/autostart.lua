-- Autostart. "hyprland.start" fires once per session, not on config reload.

local apps = require("modules.apps")
local flags = require("modules.flags")

hl.on("hyprland.start", function()
    -- Portals (OBS screen capture, screen sharing, file dialogs) are D-Bus services. They only
    -- find the Hyprland backend if they see WAYLAND_DISPLAY and XDG_CURRENT_DESKTOP, so those are
    -- pushed into the D-Bus/systemd environment first; then any portal that was already started
    -- (with the old environment) is restarted. try-restart leaves stopped services alone.
    hl.exec_cmd(
        "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP "
            .. "XDG_SESSION_TYPE XDG_SESSION_DESKTOP; "
            .. "systemctl --user try-restart xdg-desktop-portal-hyprland.service xdg-desktop-portal.service "
            .. ">/dev/null 2>&1; true"
    )

    -- Quickshell's output goes to a per-session log so startup problems can be
    -- diagnosed without a terminal: ~/.local/state/highsierra/shell.log
    -- The settings folder is made first: the shell watches files in it, and a watch cannot be set
    -- on a folder that does not exist yet.
    -- hs-shell keeps the shell running (it starts it again after a crash); without it the shell is
    -- started directly, as before.
    local logdir = apps.state_dir
    hl.exec_cmd(
        string.format(
            'mkdir -p "%s" "%s"; if [ -x %s ]; then exec %s run; fi; exec %s > "%s/shell.log" 2>&1',
            logdir,
            apps.config_dir,
            apps.shell_launcher,
            apps.shell_launcher,
            apps.shell,
            logdir
        )
    )

    -- Title bars (optional, enabled by scripts/setup-titlebars.sh): load the plugins,
    -- then reload the config so titlebars.lua finds the plugin and configures it.
    if flags.enabled("titlebars") then
        hl.exec_cmd("hyprpm reload -n && hyprctl reload")
    end
end)
