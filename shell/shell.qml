//@ pragma IconTheme breeze
import Quickshell
import "components"
import "components/dialog"
import "components/dock"
import "components/launchpad"
import "components/menubar"
import "components/missioncontrol"
import "components/notifications"
import "components/switcher"

// HighSierra-Shell entry point. Start with: qs -c highsierra
ShellRoot {
    // One wallpaper surface per screen; screens added or removed at runtime are handled by Variants.
    Variants {
        model: Quickshell.screens

        Desktop {}
    }

    // Software dimming (System Preferences > Displays), one per screen; it exists only below 100%.
    Variants {
        model: Quickshell.screens

        DimOverlay {}
    }

    // The menu bar, one per screen.
    Variants {
        model: Quickshell.screens

        MenuBar {}
    }

    // The Dock, one per screen.
    Variants {
        model: Quickshell.screens

        Dock {}
    }

    // Launchpad, one per screen (it shows on the focused screen only).
    Variants {
        model: Quickshell.screens

        Launchpad {}
    }

    // Mission Control, one per screen.
    Variants {
        model: Quickshell.screens

        MissionControl {}
    }

    // The Application Switcher, one per screen.
    Variants {
        model: Quickshell.screens

        SwitcherWindow {}
    }

    // Notification banners (they show on the focused screen) and Notification Center, one each per screen.
    Variants {
        model: Quickshell.screens

        NotificationBanners {}
    }

    Variants {
        model: Quickshell.screens

        NotificationCenter {}
    }

    // Shortcuts that Hyprland hands over (Launchpad, Mission Control, Application Switcher,
    // Notification Center).
    Shortcuts {}

    // Confirmations and "About This Computer".
    DialogLayer {}

    // Command-line access (`qs -c highsierra ipc ...`).
    ShellIpc {}
}
