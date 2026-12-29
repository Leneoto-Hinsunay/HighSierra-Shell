import QtQuick
import Quickshell
import "../../lib/prefs.js" as Logic
import "../../services"
import "../../styles"

// The System Preferences window: toolbar on top, then either the grid of panes ("Show All")
// or one pane. Back and Forward walk through the panes visited, like a browser.
// The window is a normal (floating) window of the compositor; it draws its own toolbar and
// traffic lights, so hypr/modules/titlebars.lua leaves it without a bar.
FloatingWindow {
    id: root

    // "all", or a pane id
    property var history: Logic.historyNew("all")
    readonly property string current: Logic.historyCurrent(history)
    readonly property var currentPane: Logic.paneById(current)
    property string query: ""
    readonly property var matches: Logic.search(query)

    readonly property alias toolbar: toolbar
    readonly property alias grid: grid
    readonly property alias paneLoader: paneLoader

    // The close button: the application quits (there is only this window).
    signal closeRequested()

    title: currentPane ? currentPane.title : "System Preferences"
    implicitWidth: PrefsTheme.windowWidth
    implicitHeight: PrefsTheme.windowHeight
    minimumSize: Qt.size(PrefsTheme.windowWidth, PrefsTheme.windowHeight)
    maximumSize: Qt.size(PrefsTheme.windowWidth, PrefsTheme.windowHeight)
    color: PrefsTheme.windowColor
    visible: true

    // `name` is a pane id or any name lib/prefs.js knows ("wifi", "Date & Time"); nothing
    // or an unknown name shows the grid.
    function show(name) {
        const id = Logic.normalizePane(name);
        root.history = Logic.historyGo(root.history, id === "" ? "all" : id);
        if (id === "")
            root.query = "";
    }

    function showAll() {
        root.show("");
    }

    function back() {
        root.history = Logic.historyBack(root.history);
    }

    function forward() {
        root.history = Logic.historyForward(root.history);
    }

    // Return in the search field opens the first pane that matches.
    function openFirstMatch() {
        if (root.query.trim() === "" || root.matches.length === 0)
            return;
        root.show(root.matches[0]);
        root.query = "";
    }

    function runWindowAction(action) {
        const argv = Logic.windowActionArgv(action);
        if (argv.length > 0)
            Quickshell.execDetached(argv);
    }

    PrefsToolbar {
        id: toolbar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        title: root.title
        canGoBack: Logic.historyCanBack(root.history)
        canGoForward: Logic.historyCanForward(root.history)
        query: root.query

        onCloseRequested: root.closeRequested()
        onMinimizeRequested: root.runWindowAction("minimize")
        onZoomRequested: root.runWindowAction("zoom")
        onBackRequested: root.back()
        onForwardRequested: root.forward()
        onShowAllRequested: root.showAll()
        onQueryEdited: q => root.query = q
        onSearchAccepted: root.openFirstMatch()
        onDragRequested: root.startSystemMove()
    }

    Flickable {
        id: page

        anchors.top: toolbar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentWidth: width
        contentHeight: Math.max(height, root.current === "all" ? grid.implicitHeight : (paneLoader.item ? paneLoader.item.implicitHeight : 0))
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        PaneGrid {
            id: grid

            visible: root.current === "all"
            width: page.width
            matches: root.matches
            reduceMotion: ShellConfig.reduceMotion
            iconResolver: name => Quickshell.iconPath(name, true)
            onOpened: id => root.show(id)
        }

        Loader {
            id: paneLoader

            width: page.width
            active: root.current !== "all" && root.currentPane !== null
            source: root.currentPane ? root.currentPane.file : ""
        }
    }
}
