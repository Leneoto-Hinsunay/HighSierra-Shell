import QtQuick
import Quickshell.Services.UPower
import "../../lib/menus.js" as Menus
import "../../lib/prefs.js" as Logic
import "../../services"

PrefsPane {
    id: pane

    readonly property var device: UPower.displayDevice
    readonly property bool present: device !== null && device.ready && device.isPresent
    readonly property real charge: present ? device.percentage : 0
    readonly property var detail: present ? Menus.batteryDetail(charge, device.state, device.timeToEmpty, device.timeToFull) : null

    // power-profiles-daemon: the profiles come from PowerDaemon (whatever the daemon detected); the notes
    // about degraded performance and held modes come from Quickshell's PowerProfiles.
    readonly property string degradedNote: Logic.powerDegradationNote(PowerProfiles.degradationReason)
    readonly property string holdsNote: Logic.powerHoldsNote(PowerProfiles.holds)

    Component.onCompleted: PowerDaemon.refresh()

    PrefsText {
        objectName: "noBattery"
        visible: !pane.present
        text: "This computer has no battery."
    }

    FormRow {
        visible: pane.present
        label: "Battery:"

        Column {
            width: parent.width
            spacing: 4

            PrefsText {
                secondary: false
                text: Math.round(pane.charge * 100) + "%"
            }

            PrefsText {
                text: pane.detail ? "Power Source: " + pane.detail.source : ""
            }

            PrefsText {
                text: pane.detail ? pane.detail.text : ""
            }
        }
    }

    // The profiles power-profiles-daemon detected on this computer, under the names it gives them.
    FormRow {
        visible: PowerDaemon.available
        label: "Power mode:"

        Column {
            width: parent.width
            spacing: 6

            PrefsSegmented {
                objectName: "powerProfile"
                options: PowerDaemon.profiles
                current: PowerDaemon.active
                onSelected: id => PowerDaemon.setProfile(id)
            }

            PrefsText {
                objectName: "powerProfileNote"
                visible: text !== ""
                text: Logic.powerProfileNote(PowerDaemon.active)
            }

            PrefsText {
                objectName: "powerProfileDegraded"
                visible: text !== ""
                text: pane.degradedNote
            }

            PrefsText {
                objectName: "powerProfileHolds"
                visible: text !== ""
                text: pane.holdsNote
            }
        }
    }

    PrefsText {
        objectName: "noPowerDaemon"
        visible: PowerDaemon.checked && !PowerDaemon.available
        text: "No power modes were found. They come from power-profiles-daemon, which is not installed, not running, or detected no profile on this computer. To install it: sudo pacman -S power-profiles-daemon, then restart the shell."
    }

    FormRow {
        visible: pane.present
        label: "Menu bar:"

        PrefsCheckBox {
            objectName: "showPercentage"
            text: "Show battery percentage"
            checked: ShellConfig.batteryShowPercentage
            onToggled: ShellConfig.setValue("batteryShowPercentage", !ShellConfig.batteryShowPercentage)
        }
    }

    PrefsText {
        text: "Sleep and screen-off timers are not set here: they belong to your idle daemon (hypridle, for example), which the shell does not include."
    }
}
