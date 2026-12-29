import QtQuick
import Quickshell.Services.Pipewire
import "../../services"

PrefsPane {
    id: pane

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var outputs: Pipewire.nodes.values.filter(node => node.isSink && !node.isStream && node.audio)
    readonly property var inputs: Pipewire.nodes.values.filter(node => !node.isSink && !node.isStream && node.audio)

    function nameOf(node) {
        return node.nickname || node.description || node.name;
    }

    // The volume and mute state of a node are only valid while it is tracked.
    PwObjectTracker {
        objects: pane.outputs.concat(pane.inputs)
    }

    PrefsText {
        heading: true
        text: "Output"
    }

    PrefsList {
        objectName: "outputs"
        visibleRows: 4
        emptyText: "No sound output was found. Is PipeWire running?"
        model: pane.outputs.map(node => ({ id: node.name, label: pane.nameOf(node) }))
        current: pane.sink ? pane.sink.name : ""
        onSelected: id => Pipewire.preferredDefaultAudioSink = pane.outputs.find(node => node.name === id)
    }

    FormRow {
        visible: pane.sink !== null && pane.sink.audio !== null
        label: "Output volume:"

        Column {
            width: parent.width
            spacing: 6

            PrefsSlider {
                objectName: "outputVolume"
                leftLabel: "Quiet"
                rightLabel: "Loud"
                value: pane.sink && pane.sink.audio ? pane.sink.audio.volume : 0
                onMoved: v => pane.sink.audio.volume = v
            }

            PrefsCheckBox {
                objectName: "outputMute"
                text: "Mute"
                checked: pane.sink && pane.sink.audio ? pane.sink.audio.muted : false
                onToggled: pane.sink.audio.muted = !pane.sink.audio.muted
            }
        }
    }

    PrefsText {
        heading: true
        text: "Input"
    }

    PrefsList {
        objectName: "inputs"
        visibleRows: 4
        emptyText: "No sound input was found."
        model: pane.inputs.map(node => ({ id: node.name, label: pane.nameOf(node) }))
        current: pane.source ? pane.source.name : ""
        onSelected: id => Pipewire.preferredDefaultAudioSource = pane.inputs.find(node => node.name === id)
    }

    FormRow {
        visible: pane.source !== null && pane.source.audio !== null
        label: "Input volume:"

        Column {
            width: parent.width
            spacing: 6

            PrefsSlider {
                objectName: "inputVolume"
                leftLabel: "Low"
                rightLabel: "High"
                value: pane.source && pane.source.audio ? pane.source.audio.volume : 0
                onMoved: v => pane.source.audio.volume = v
            }

            PrefsCheckBox {
                objectName: "inputMute"
                text: "Mute"
                checked: pane.source && pane.source.audio ? pane.source.audio.muted : false
                onToggled: pane.source.audio.muted = !pane.source.audio.muted
            }
        }
    }
}
