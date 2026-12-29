import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../services"
import "../../styles"

// Modal dialogs: the confirmation behind Restart, Shut Down, Log Out and Force Quit, and
// "About This Computer". Shown over everything on the focused screen; the rest dims.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: layer

        required property var modelData

        readonly property bool showing: Session.pending !== null || Session.aboutOpen
        readonly property bool onFocusedScreen: !Hyprland.focusedMonitor || Hyprland.focusedMonitor.name === modelData.name

        screen: modelData
        visible: showing && onFocusedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "hs-dialog"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        function dismiss() {
            Session.cancel();
            Session.aboutOpen = false;
        }

        // The confirmation when there is one, else "About This Computer".
        readonly property Item activeSheet: Session.pending !== null ? sheet : about

        onVisibleChanged: {
            if (visible)
                activeSheet.forceActiveFocus();
        }

        onActiveSheetChanged: {
            if (visible)
                activeSheet.forceActiveFocus();
        }

        Rectangle {
            anchors.fill: parent
            color: MenuTheme.scrimColor

            MouseArea {
                anchors.fill: parent
                onClicked: layer.dismiss()
            }
        }

        DialogSheet {
            id: sheet

            visible: Session.pending !== null
            anchors.centerIn: parent
            width: 360

            title: Session.pending ? Session.pending.title : ""
            message: Session.pending ? Session.pending.message : ""
            confirmText: Session.pending ? Session.pending.confirmText : "OK"
            showCancel: true

            onAccepted: Session.accept()
            onCancelled: layer.dismiss()
        }

        AboutSheet {
            id: about

            visible: Session.pending === null && Session.aboutOpen
            anchors.centerIn: parent
            width: implicitWidth

            title: SystemInfo.osName !== "" ? SystemInfo.osName : "About This Computer"
            logoSource: SystemInfo.logoUrl
            sections: SystemInfo.sections
            canCopy: SystemInfo.canCopy

            onAccepted: layer.dismiss()
            onCopyRequested: text => Quickshell.execDetached(["wl-copy", "--", text])
        }
    }
}
