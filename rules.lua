-- Window and layer rules.

-- Every window floats by default, like macOS. Rules are evaluated in order, so
-- later rules override this one.
hl.window_rule({
    name  = "hs-float-by-default",
    match = { class = ".*" },

    float  = true,
    center = true,
})

-- Window size is managed through the shell; ignore client maximize requests.
hl.window_rule({
    name  = "hs-suppress-maximize",
    match = { class = ".*" },

    suppress_event = "maximize",
})

-- Fix drag issues with XWayland popups (upstream recommendation).
hl.window_rule({
    name  = "hs-fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- The wallpaper surface must not animate in or out.
hl.layer_rule({
    name  = "hs-desktop-no-anim",
    match = { namespace = "^hs-desktop$" },

    no_anim = true,
})

-- Software dimming (System Preferences > Displays) is a plain dark layer: it must appear at once,
-- without the compositor's fade, and it is never blurred.
hl.layer_rule({
    name  = "hs-dim-no-anim",
    match = { namespace = "^hs-dim$" },

    no_anim = true,
})

-- The menu bar is translucent: blur what is behind it. Its dropdown menus are popups of
-- this layer surface, so blur_popups covers them too. ignore_alpha leaves fully
-- transparent pixels unblurred.
hl.layer_rule({
    name  = "hs-menubar-blur",
    match = { namespace = "^hs-menubar$" },

    blur         = true,
    blur_popups  = true,
    ignore_alpha = 0.2,
    no_anim      = true,
})

-- Tray menus (fcitx5, network, ...) are layer surfaces of their own, drawn like the bar's menus.
hl.layer_rule({
    name  = "hs-tray-menu-blur",
    match = { namespace = "^hs-tray-menu$" },

    blur         = true,
    ignore_alpha = 0.2,
    no_anim      = true,
})

-- The Dock is translucent glass: blur what is behind it. It animates itself (slides, and
-- magnifies), so the compositor's layer animation is switched off for it.
hl.layer_rule({
    name  = "hs-dock-blur",
    match = { namespace = "^hs-dock$" },

    blur         = true,
    ignore_alpha = 0.2,
    no_anim      = true,
})

-- The thin strip that reveals an auto-hidden Dock must appear and vanish instantly.
hl.layer_rule({
    name  = "hs-dock-trigger-no-anim",
    match = { namespace = "^hs-dock-trigger$" },

    no_anim = true,
})

-- Launchpad, Mission Control and the Application Switcher are full-screen layers that fade
-- themselves in and out. The compositor blurs what is behind them (for the switcher, only
-- behind its panel); ignore_alpha leaves fully transparent pixels unblurred.
hl.layer_rule({
    name  = "hs-launchpad-blur",
    match = { namespace = "^hs-launchpad$" },

    blur         = true,
    ignore_alpha = 0.2,
    no_anim      = true,
})

hl.layer_rule({
    name  = "hs-mission-control-blur",
    match = { namespace = "^hs-mission-control$" },

    blur         = true,
    ignore_alpha = 0.2,
    no_anim      = true,
})

hl.layer_rule({
    name  = "hs-switcher-no-anim",
    match = { namespace = "^hs-switcher$" },

    blur         = true,
    ignore_alpha = 0.2,
    no_anim      = true,
})

-- Notification banners and Notification Center: translucent surfaces that animate themselves
-- (banners slide in; the panel slides from the right edge).
hl.layer_rule({
    name  = "hs-notification-banner",
    match = { namespace = "^hs-notification-banner$" },

    blur         = true,
    ignore_alpha = 0.2,
    no_anim      = true,
})

hl.layer_rule({
    name  = "hs-notification-center",
    match = { namespace = "^hs-notification-center$" },

    blur         = true,
    ignore_alpha = 0.2,
    no_anim      = true,
})
