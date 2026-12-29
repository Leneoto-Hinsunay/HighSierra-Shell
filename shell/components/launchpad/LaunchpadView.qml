import QtQuick
import "../../lib/launchpad.js" as LaunchpadLogic
import "../../styles"

// The Launchpad's contents: search pill, pages of application icons, page dots.
// Purely presentational: the window around it supplies the applications and reacts to
// `launched` and `dismissed`. The keyboard works from the first moment: typing searches,
// the arrow keys move the selection, Return launches, Escape clears the search and then closes.
FocusScope {
    id: root

    // Apps from lib/launchpad.js (each with an `iconUrl`).
    property var apps: []
    property bool reduceMotion: false

    // The search text, and the selected result (-1 = none). Both follow the search field.
    property string query: ""
    property int selected: -1
    property int page: 0

    signal launched(var app)
    signal dismissed

    readonly property var results: LaunchpadLogic.search(apps, query)
    readonly property var gridInfo: LaunchpadLogic.grid(width, height, {
        cellWidth: LaunchpadTheme.cellWidth,
        cellHeight: LaunchpadTheme.cellHeight,
        widthFraction: LaunchpadTheme.gridWidthFraction,
        heightFraction: LaunchpadTheme.gridHeightFraction,
        minCols: LaunchpadTheme.minColumns,
        maxCols: LaunchpadTheme.maxColumns,
        minRows: LaunchpadTheme.minRows,
        maxRows: LaunchpadTheme.maxRows
    })
    readonly property int cols: gridInfo.cols
    readonly property int rows: gridInfo.rows
    readonly property int perPage: gridInfo.perPage
    readonly property int pageTotal: LaunchpadLogic.pageCount(results.length, perPage)

    readonly property alias searchInput: input
    readonly property alias pager: pager
    readonly property bool dragging: swipe.active

    // The pages may shrink (a search, a smaller window): keep the page in range.
    onPageTotalChanged: page = Math.max(0, Math.min(page, pageTotal - 1))
    onSelectedChanged: {
        if (selected >= 0)
            page = LaunchpadLogic.pageOf(selected, perPage);
    }
    // These handlers compute the matches themselves: a change handler can run before the
    // `results` binding has been re-evaluated, and would then see the previous matches.
    onQueryChanged: {
        const found = LaunchpadLogic.search(apps, query);
        selected = found.length > 0 && query.trim() !== "" ? 0 : -1;
        page = 0;
    }
    onAppsChanged: selected = Math.min(selected, LaunchpadLogic.search(apps, query).length - 1)

    function goToPage(index) {
        page = Math.max(0, Math.min(pageTotal - 1, index));
        // A selection on another page would pull the page back; follow the page instead.
        if (selected >= 0 && LaunchpadLogic.pageOf(selected, perPage) !== page)
            selected = Math.min(results.length - 1, page * perPage);
    }

    function move(key) {
        selected = LaunchpadLogic.move(selected, key, { count: results.length, cols: cols, perPage: perPage });
    }

    function launchSelected() {
        const index = selected >= 0 ? selected : (query.trim() !== "" && results.length > 0 ? 0 : -1);
        if (index >= 0 && index < results.length)
            launched(results[index]);
    }

    // Escape: first clear the search, then close.
    function handleEscape() {
        if (input.text !== "")
            input.text = "";
        else
            dismissed();
    }

    // Start from a clean slate: no search, the first page, the keyboard in the search field.
    function reset() {
        input.text = "";
        selected = -1;
        page = 0;
        forceActiveFocus();
    }

    // The icon of result number `index` (for tests), or null when its page is not built.
    function iconAt(index) {
        const holder = pager.pages.itemAt(Math.floor(index / perPage));
        return holder ? holder.icons.itemAt(index % perPage) : null;
    }

    // ---- click on the backdrop closes ---------------------------------------------------
    MouseArea {
        anchors.fill: parent
        onClicked: root.dismissed()
    }

    // ---- search pill ---------------------------------------------------------------------------
    Rectangle {
        id: pill

        width: LaunchpadTheme.searchWidth
        height: LaunchpadTheme.searchHeight
        radius: height / 2
        anchors.horizontalCenter: parent.horizontalCenter
        y: LaunchpadTheme.searchTopMargin
        color: LaunchpadTheme.searchColor
        border.width: 1
        border.color: LaunchpadTheme.searchBorderColor

        Text {
            visible: input.text === "" && input.preeditText === ""
            anchors.centerIn: parent
            text: LaunchpadTheme.searchPlaceholder
            color: LaunchpadTheme.searchPlaceholderColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: LaunchpadTheme.searchFontSize
        }

        TextInput {
            id: input

            focus: true
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter
            horizontalAlignment: TextInput.AlignHCenter
            color: LaunchpadTheme.searchTextColor
            selectionColor: LaunchpadTheme.selectionColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: LaunchpadTheme.searchFontSize
            clip: true
            onTextChanged: root.query = text

            Keys.onPressed: event => {
                event.accepted = true;
                switch (event.key) {
                case Qt.Key_Escape:
                    root.handleEscape();
                    break;
                case Qt.Key_Return:
                case Qt.Key_Enter:
                    root.launchSelected();
                    break;
                case Qt.Key_Left:
                    root.move("left");
                    break;
                case Qt.Key_Right:
                    root.move("right");
                    break;
                case Qt.Key_Up:
                    root.move("up");
                    break;
                case Qt.Key_Down:
                    root.move("down");
                    break;
                case Qt.Key_PageUp:
                    root.move("pageup");
                    break;
                case Qt.Key_PageDown:
                    root.move("pagedown");
                    break;
                case Qt.Key_Home:
                    root.move("home");
                    break;
                case Qt.Key_End:
                    root.move("end");
                    break;
                case Qt.Key_Tab:
                case Qt.Key_Backtab:
                    break;
                default:
                    event.accepted = false;   // typing goes to the field
                }
            }
        }
    }

    // ---- the pages --------------------------------------------------------------------------------
    readonly property real gridWidth: cols * LaunchpadTheme.cellWidth
    readonly property real gridHeight: rows * LaunchpadTheme.cellHeight
    readonly property real gridTop: {
        const top = LaunchpadTheme.searchTopMargin + LaunchpadTheme.searchHeight + 24;
        const bottom = height - LaunchpadTheme.dotsBottomMargin - 28;
        return top + Math.max(0, (bottom - top - gridHeight) / 2);
    }

    Item {
        id: viewport

        y: root.gridTop
        width: root.width
        height: root.gridHeight
        clip: true

        Item {
            id: pager

            readonly property alias pages: pagesRepeater
            // While a finger or mouse drags the pages, they follow it.
            property real dragOffset: swipe.active ? swipe.translation.x : 0

            width: root.width
            height: parent.height
            x: -root.page * root.width + dragOffset

            Behavior on x {
                enabled: !swipe.active && !root.reduceMotion
                NumberAnimation {
                    duration: LaunchpadTheme.pageMs
                    easing.type: Easing.OutCubic
                }
            }

            Repeater {
                id: pagesRepeater

                model: root.pageTotal

                delegate: Item {
                    id: holder

                    required property int index
                    readonly property alias icons: iconRepeater

                    x: index * root.width
                    width: root.width
                    height: root.gridHeight

                    Grid {
                        x: (root.width - root.gridWidth) / 2
                        columns: root.cols

                        Repeater {
                            id: iconRepeater

                            model: LaunchpadLogic.pageItems(root.results, holder.index, root.perPage)

                            delegate: LaunchpadIcon {
                                required property var modelData
                                required property int index

                                app: modelData
                                selected: holder.index * root.perPage + index === root.selected
                                onClicked: root.launched(modelData)
                            }
                        }
                    }
                }
            }
        }

        DragHandler {
            id: swipe

            target: null
            xAxis.enabled: true
            yAxis.enabled: false
            enabled: root.pageTotal > 1
            onActiveChanged: {
                if (active)
                    return;
                const threshold = root.width * LaunchpadTheme.swipeFraction;
                if (translation.x < -threshold)
                    root.goToPage(root.page + 1);
                else if (translation.x > threshold)
                    root.goToPage(root.page - 1);
            }
        }
    }

    // Mouse wheel and touchpad scrolling turn the page, at most once in a while.
    Timer {
        id: wheelPause

        interval: LaunchpadTheme.wheelThrottleMs
    }

    WheelHandler {
        target: null
        onWheel: event => {
            if (wheelPause.running || root.pageTotal < 2)
                return;
            const delta = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y) ? event.angleDelta.x : -event.angleDelta.y;
            if (delta === 0)
                return;
            root.goToPage(root.page + (delta > 0 ? 1 : -1));
            wheelPause.restart();
        }
    }

    // ---- no results ------------------------------------------------------------------------------------
    Text {
        visible: root.query.trim() !== "" && root.results.length === 0
        anchors.centerIn: parent
        text: "No Results"
        color: LaunchpadTheme.emptyColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: LaunchpadTheme.emptyFontSize
    }

    // ---- page dots -------------------------------------------------------------------------------------
    Row {
        id: dots

        visible: root.pageTotal > 1
        spacing: LaunchpadTheme.dotGap
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - LaunchpadTheme.dotsBottomMargin

        Repeater {
            model: root.pageTotal

            delegate: Rectangle {
                required property int index

                width: LaunchpadTheme.dotSize
                height: LaunchpadTheme.dotSize
                radius: width / 2
                color: index === root.page ? LaunchpadTheme.dotActiveColor : LaunchpadTheme.dotColor

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    onClicked: root.goToPage(index)
                }
            }
        }
    }
}
