import QtQuick
import "../../lib/prefs.js" as Logic
import "../../services"

PrefsPane {
    FormRow {
        label: "Tracking speed:"

        PrefsSlider {
            objectName: "pointerSpeed"
            leftLabel: "Slow"
            rightLabel: "Fast"
            value: Logic.pointerSpeedToSlider(InputSettings.values.pointerSpeed)
            onMoved: v => InputSettings.set({ pointerSpeed: Logic.sliderToPointerSpeed(v) })
        }
    }

    FormRow {
        label: "Scrolling speed:"

        PrefsSlider {
            objectName: "scrollSpeed"
            leftLabel: "Slow"
            rightLabel: "Fast"
            value: Logic.scrollSpeedToSlider(InputSettings.values.scrollSpeed)
            onMoved: v => InputSettings.set({ scrollSpeed: Logic.sliderToScrollSpeed(v) })
        }
    }

    FormRow {
        label: "Scroll direction:"

        PrefsCheckBox {
            objectName: "naturalScroll"
            text: "Natural"
            description: "Content follows your fingers (or the wheel), as on a Mac."
            checked: InputSettings.values.naturalScroll
            onToggled: InputSettings.set({ naturalScroll: !InputSettings.values.naturalScroll })
        }
    }

    FormRow {
        label: "Touchpad:"

        Column {
            width: parent.width
            spacing: 8

            PrefsCheckBox {
                objectName: "tapToClick"
                text: "Tap to click"
                checked: InputSettings.values.tapToClick
                onToggled: InputSettings.set({ tapToClick: !InputSettings.values.tapToClick })
            }

            PrefsCheckBox {
                objectName: "secondaryClick"
                text: "Secondary click with two fingers"
                checked: InputSettings.values.secondaryClick
                onToggled: InputSettings.set({ secondaryClick: !InputSettings.values.secondaryClick })
            }

            PrefsCheckBox {
                objectName: "disableWhileTyping"
                text: "Ignore the touchpad while typing"
                checked: InputSettings.values.disableWhileTyping
                onToggled: InputSettings.set({ disableWhileTyping: !InputSettings.values.disableWhileTyping })
            }
        }
    }

    PrefsText {
        text: "Changes apply at once and are kept in ~/.config/highsierra/input-overrides.lua. The settings above apply to every pointing device; per-device settings are not offered."
    }

    PrefsButton {
        objectName: "restoreDefaults"
        text: "Restore Defaults"
        onClicked: InputSettings.reset()
    }
}
