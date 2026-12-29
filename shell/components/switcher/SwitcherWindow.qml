import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services"
import "../../styles"
import "../../lib/switcher.js" as SwitcherLogic

// The Application Switcher's window. One per screen, always mapped as an invisible 1x1
// surface that takes no input: when it is needed it only has to grow and ask for the
// keyboard, which is much quicker than creating a window, and a quick press-and-release
// of the shortcut must not outrun it. (If the modifier were let go before the window had
// the keyboard, the release would never be seen.)
//
// While open it owns the keyboard, so letting go of the modifier that opened it switches.
Scope {
    id: root

    // Set by Variants.
    required property var modelData
    readonly property string screenName: modelData.name

    readonly property bool active: Overlays.switcherOpen && Overlays.screenName === screenName
    // The panel itself only appears after a moment, so a quick tap switches without a flash.
    property bool panelShown: false

    readonly property alias view: view
    readonly property alias showTimer: showTimer
    readonly property alias watchdog: watchdog

    // Qt key codes that end the gesture when released (see lib/switcher.js).
    readonly property var endKeys: ({
        meta: Qt.Key_Meta,
        alt: Qt.Key_Alt,
        control: Qt.Key_Control,
        superL: Qt.Key_Super_L,
        superR: Qt.Key_Super_R
    })

    onActiveChanged: {
        panelShown = false;
        if (active) {
            showTimer.restart();
            watchdog.restart();
        } else {
            showTimer.stop();
            watchdog.stop();
        }
    }

    Timer {
        id: showTimer

        interval: SwitcherTheme.showDelayMs
        onTriggered: root.panelShown = true
    }

    // A missed key release must never leave the keyboard locked: close after a while.
    Timer {
        id: watchdog

        interval: SwitcherTheme.watchdogMs
        onTriggered: AppSwitcher.cancel()
    }

    Connections {
        target: AppSwitcher

        function onIndexChanged() {
            if (root.active)
                watchdog.restart();
        }
    }

    // ---- keys (also called by tests) -----------------------------------------------------------------
    function handlePress(key, autoRepeat) {
        if (!active)
            return false;
        switch (key) {
        case Qt.Key_Escape:
            AppSwitcher.cancel();
            return true;
        case Qt.Key_Left:
        case Qt.Key_Backtab:
            AppSwitcher.previous();
            return true;
        case Qt.Key_Right:
        case Qt.Key_Tab:
            AppSwitcher.next();
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            AppSwitcher.commit();
            return true;
        }
        return false;
    }

    function handleRelease(key, autoRepeat) {
        if (!active || autoRepeat)
            return false;
        if (SwitcherLogic.endsGesture(key, endKeys)) {
            AppSwitcher.commit();
            return true;
        }
        return false;
    }

    PanelWindow {
        screen: root.modelData
        color: "transparent"
        visible: true

        // Idle: a 1x1 corner. Open: the whole screen, so a click anywhere cancels.
        anchors {
            left: true
            top: true
            right: root.active
            bottom: root.active
        }
        implicitWidth: 1
        implicitHeight: 1
        exclusionMode: ExclusionMode.Ignore

        // Idle, no input at all (a Region is empty unless it is given a size or an item).
        mask: Region {
            item: root.active ? screenArea : null
        }

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "hs-switcher"
        WlrLayershell.keyboardFocus: root.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        FocusScope {
            id: screenArea

            anchors.fill: parent
            focus: true

            Keys.onPressed: event => event.accepted = root.handlePress(event.key, event.isAutoRepeat)
            Keys.onReleased: event => event.accepted = root.handleRelease(event.key, event.isAutoRepeat)

            // A click outside the panel cancels.
            MouseArea {
                anchors.fill: parent
                enabled: root.active
                onClicked: AppSwitcher.cancel()
            }

            SwitcherView {
                id: view

                anchors.centerIn: parent
                visible: root.active
                opacity: root.panelShown ? 1 : 0
                entries: AppSwitcher.entries
                index: AppSwitcher.index
                maxWidth: screenArea.width * SwitcherTheme.maxWidthFraction

                Behavior on opacity {
                    NumberAnimation {
                        duration: ShellConfig.reduceMotion ? 0 : SwitcherTheme.fadeMs
                    }
                }

                onChosen: i => {
                    AppSwitcher.select(i);
                    AppSwitcher.commit();
                }
            }
        }
    }
}
