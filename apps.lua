-- Default programs shared by binds and autostart. Change them here only.
return {
    -- Any terminal emulator that is installed.
    terminal = "kitty",
    -- Command that launches the desktop shell (Quickshell config "highsierra").
    shell = "qs -c highsierra",
    -- Screenshots (grim + slurp). Spectacle cannot be used on Hyprland: it takes its pictures
    -- through KWin, which is not running here. Installed by install.sh.
    screenshot = '"${XDG_DATA_HOME:-$HOME/.local/share}/highsierra/bin/hs-screenshot"',
    -- Supervisor that starts the shell and starts it again if it ends (scripts/hs-shell, installed
    -- by install.sh). When it is not there, the shell is started directly.
    shell_launcher = '"${XDG_DATA_HOME:-$HOME/.local/share}/highsierra/bin/hs-shell"',
    -- Folder of the settings files (shell.json and the flags). Shell syntax, like state_dir.
    config_dir = "${XDG_CONFIG_HOME:-$HOME/.config}/highsierra",
    -- Where the shell's log goes (shell syntax: the command that uses it runs under sh, and
    -- must put it in double quotes).
    state_dir = "${XDG_STATE_HOME:-$HOME/.local/state}/highsierra",
}
