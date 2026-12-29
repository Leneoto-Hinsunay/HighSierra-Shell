-- Environment variables, applied before the compositor initialises.

-- Cursor
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Toolkit backends: prefer Wayland, fall back to X11.
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")

-- Session identity. xdg-desktop-portal chooses its backend from XDG_CURRENT_DESKTOP; without
-- "Hyprland" here, OBS (PipeWire screen capture) and every other portal client find no
-- screen-cast backend. autostart.lua pushes these into the D-Bus / systemd environment too.
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
