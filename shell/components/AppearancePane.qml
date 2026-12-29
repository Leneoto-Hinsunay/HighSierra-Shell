import QtQuick
import "../../services"

PrefsPane {
    PrefsCheckBox {
        objectName: "reduceMotion"
        text: "Reduce motion"
        description: "Replaces bouncing, sliding and magnifying with instant changes, in the shell and in Hyprland."
        checked: ShellConfig.reduceMotion
        onToggled: {
            ShellConfig.setReduceMotion(!ShellConfig.reduceMotion);
            ShellConfig.reloadCompositor();
        }
    }

    PrefsCheckBox {
        objectName: "safeMode"
        text: "Safe mode"
        description: "No blur, no shadows and a software cursor, and no animations. For virtual machines and weak graphics. Hyprland reloads its configuration when you change it."
        checked: ShellConfig.safeMode
        onToggled: {
            ShellConfig.setSafeMode(!ShellConfig.safeMode);
            ShellConfig.reloadCompositor();
        }
    }
}
