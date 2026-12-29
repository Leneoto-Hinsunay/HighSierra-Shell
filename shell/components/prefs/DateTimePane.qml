import QtQuick
import Quickshell
import "../../lib/menus.js" as Menus
import "../../services"

PrefsPane {
    SystemClock {
        id: clock

        precision: SystemClock.Seconds
    }

    FormRow {
        label: "Menu bar clock:"

        Column {
            width: parent.width
            spacing: 8

            PrefsText {
                objectName: "preview"
                secondary: false
                text: Menus.clockText(clock.date, {
                    use24Hour: ShellConfig.clock24Hour,
                    showDate: ShellConfig.clockShowDate,
                    showSeconds: ShellConfig.clockShowSeconds
                })
            }

            PrefsCheckBox {
                objectName: "clock24Hour"
                text: "Use a 24-hour clock"
                checked: ShellConfig.clock24Hour
                onToggled: ShellConfig.setValue("clock24Hour", !ShellConfig.clock24Hour)
            }

            PrefsCheckBox {
                objectName: "showDate"
                text: "Show the date"
                checked: ShellConfig.clockShowDate
                onToggled: ShellConfig.setValue("clockShowDate", !ShellConfig.clockShowDate)
            }

            PrefsCheckBox {
                objectName: "showSeconds"
                text: "Show the time with seconds"
                checked: ShellConfig.clockShowSeconds
                onToggled: ShellConfig.setValue("clockShowSeconds", !ShellConfig.clockShowSeconds)
            }
        }
    }

    PrefsText {
        text: "The time zone and the system clock are set with your system's own tools (timedatectl)."
    }
}
