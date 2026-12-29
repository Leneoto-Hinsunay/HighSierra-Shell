import QtQuick
import "../../lib/prefs.js" as Logic
import "../../services"

PrefsPane {
    FormRow {
        label: "Key Repeat:"

        Column {
            width: parent.width
            spacing: 2

            PrefsSlider {
                objectName: "repeatRate"
                leftLabel: "Off"
                rightLabel: "Fast"
                value: Logic.repeatRateToSlider(InputSettings.values.repeatRate)
                onMoved: v => InputSettings.set({ repeatRate: Logic.sliderToRepeatRate(v) })
            }

            PrefsText {
                text: InputSettings.values.repeatRate === 0 ? "Keys do not repeat."
                    : InputSettings.values.repeatRate + " repeats a second"
            }
        }
    }

    FormRow {
        label: "Delay Until Repeat:"

        Column {
            width: parent.width
            spacing: 2

            PrefsSlider {
                objectName: "repeatDelay"
                leftLabel: "Long"
                rightLabel: "Short"
                value: Logic.delayToSlider(InputSettings.values.repeatDelay)
                onMoved: v => InputSettings.set({ repeatDelay: Logic.sliderToDelay(v) })
            }

            PrefsText {
                text: InputSettings.values.repeatDelay + " ms"
            }
        }
    }

    PrefsText {
        text: "Changes apply at once and are kept in ~/.config/highsierra/input-overrides.lua. The keyboard layout is set in hypr/modules/input.lua."
    }

    PrefsButton {
        objectName: "restoreDefaults"
        text: "Restore Defaults"
        onClicked: InputSettings.reset()
    }
}
