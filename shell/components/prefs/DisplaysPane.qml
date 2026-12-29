import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../lib/prefs.js" as Logic
import "../../services"

PrefsPane {
    id: pane

    Component.onCompleted: {
        Brightness.refresh();
        DisplayBrightness.probe();
        Hyprland.refreshMonitors();
    }

    // The built-in display (a laptop): its backlight, through brightnessctl.
    FormRow {
        visible: Brightness.available
        label: "Brightness:"

        PrefsSlider {
            objectName: "brightnessSlider"
            leftLabel: "Dim"
            rightLabel: "Bright"
            value: Brightness.percent / 100
            onMoved: v => Brightness.set(v * 100)
        }
    }

    PrefsText {
        objectName: "noBrightness"
        visible: !Brightness.available
        text: "No built-in display backlight was found (or brightnessctl is not installed). Each display below has its own brightness slider instead."
    }

    PrefsText {
        heading: true
        text: "Connected displays"
    }

    Repeater {
        model: Quickshell.screens

        FormRow {
            id: row

            required property var modelData
            readonly property var monitor: Hyprland.monitorFor(modelData)
            // "backlight" (the slider at the top), "ddc" (the monitor's own brightness), "software" or "probing".
            readonly property string method: DisplayBrightness.methodFor(modelData.name)
            readonly property string note: Logic.brightnessNote(method, DisplayBrightness.ddcProblem, Logic.isInternalOutput(modelData.name))

            label: modelData.name + ":"

            Column {
                width: parent.width
                spacing: 6

                PrefsText {
                    text: Logic.describeDisplay(row.modelData, row.monitor ? row.monitor.lastIpcObject : null)
                    secondary: false
                }

                PrefsSlider {
                    objectName: "displayBrightness-" + row.modelData.name
                    visible: row.method === "ddc" || row.method === "software"
                    leftLabel: "Dim"
                    rightLabel: "Bright"
                    value: DisplayBrightness.sliderValue(row.modelData.name)
                    onMoved: v => DisplayBrightness.moveSlider(row.modelData.name, v)
                }

                PrefsText {
                    objectName: "brightnessNote-" + row.modelData.name
                    visible: row.note !== ""
                    text: row.note
                }
            }
        }
    }

    PrefsText {
        text: "Resolution, scale and the arrangement of displays are set in hypr/modules/monitors.lua."
    }
}
