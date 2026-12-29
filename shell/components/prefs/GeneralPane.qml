import QtQuick
import "../../services"

PrefsPane {
    PrefsCheckBox {
        objectName: "livePreviews"
        text: "Show live window previews in Mission Control"
        description: "Mission Control shows each window as it is now instead of a still picture. This uses more graphics power while it is open."
        checked: ShellConfig.missionControlLivePreviews
        onToggled: ShellConfig.setValue("missionControlLivePreviews", !ShellConfig.missionControlLivePreviews)
    }
}
