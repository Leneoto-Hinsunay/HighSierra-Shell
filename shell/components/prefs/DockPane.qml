import QtQuick
import "../../lib/prefs.js" as Logic
import "../../services"

PrefsPane {
    FormRow {
        label: "Size:"

        PrefsSlider {
            objectName: "sizeSlider"
            leftLabel: "Small"
            rightLabel: "Large"
            value: Logic.dockSizeToSlider(ShellConfig.dockIconSize)
            onMoved: v => ShellConfig.setValue("dockIconSize", Logic.sliderToDockSize(v))
        }
    }

    FormRow {
        label: "Magnification:"

        Column {
            width: parent.width
            spacing: 8

            PrefsCheckBox {
                objectName: "magnification"
                text: "Icons grow when the pointer is over them"
                checked: ShellConfig.dockMagnification
                onToggled: ShellConfig.setValue("dockMagnification", !ShellConfig.dockMagnification)
            }

            PrefsSlider {
                objectName: "magnificationSlider"
                enabled: ShellConfig.dockMagnification
                leftLabel: "Min"
                rightLabel: "Max"
                value: Logic.maxScaleToSlider(ShellConfig.dockMaxScale)
                onMoved: v => ShellConfig.setValue("dockMaxScale", Logic.sliderToMaxScale(v))
            }
        }
    }

    FormRow {
        label: "Hiding:"

        PrefsCheckBox {
            objectName: "autoHide"
            text: "Automatically hide and show the Dock"
            checked: ShellConfig.dockAutoHide
            onToggled: ShellConfig.setValue("dockAutoHide", !ShellConfig.dockAutoHide)
        }
    }
}
