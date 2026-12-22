import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"
import "../js/Untis.js" as Untis
import "../js/Timetable.js" as TT
import "../js/Db.js" as Db

Page {
    id: page
    allowedOrientations: Orientation.All

    property string anchor: ""          // first visible day (or Monday of the week)
    property var dates: []
    property var rawByWeek: ({})        // Monday -> raw periods from the server
    property var items: []
    property var units: []
    property int startMin: 8 * 60
    property int endMin: 16 * 60
    property int pending: 0
    property bool failed: false
    property string error: ""
    property int token: 0

    // The setting says how many days to show; tapping a day or the menu entry
    // switches temporarily (-1 = follow the setting).
    property int dayOverride: -1
    property bool suppressModeChange: false
    readonly property int settingDays: AppState.get("viewDays")
    readonly property int viewDays: dayOverride >= 0 ? dayOverride : settingDays
    readonly property bool busy: pending > 0

    // ------------------------------------------------------------------ data

    function rebuild() {
        var raw = []
        var weeks = TT.weeksOf(dates)
        for (var i = 0; i < weeks.length; ++i)
            raw = raw.concat(rawByWeek[weeks[i]] || [])
        var win = TT.hourWindow(AppState.timeGrid, AppState.get("hourFirst"), AppState.get("hourLast"))
        var built = TT.clipToWindow(AppState.itemsOf(raw), win)
        if (AppState.get("groupOverlaps"))
            built = TT.groupDense(built, AppState.get("groupThreshold"))
        var range = TT.timeRange(AppState.timeGrid, dates, built, win)
        units = TT.axisUnits(AppState.timeGrid, dates, win, AppState.get("resetHourNumbers"))
        startMin = range.start
        endMin = range.end
        items = built
    }

    // Shows the cache at once, then asks the server for fresh data.
    function refresh() {
        if (!AppState.profile)
            return
        var myToken = ++token
        dates = TT.visibleDates(anchor, viewDays, AppState.timeGrid)
        var weeks = TT.weeksOf(dates)
        var raw = {}
        for (var i = 0; i < weeks.length; ++i) {
            var cached = Db.getJson(AppState.cacheKey(weeks[i]), null)
            if (cached)
                raw[weeks[i]] = cached
        }
        rawByWeek = raw
        rebuild()

        error = ""
        failed = false
        pending = weeks.length
        for (var w = 0; w < weeks.length; ++w)
            fetchWeek(weeks[w], myToken)
    }

    function fetchWeek(monday, myToken) {
        Untis.getTimetable(AppState.profile, monday, TT.addDays(monday, 6), AppState.masterIsEmpty(), function (err, result) {
            if (myToken !== token)
                return
            pending = Math.max(0, pending - 1)
            if (err) {
                failed = true
                error = AppState.errorText(err)
                return
            }
            Db.setJson(AppState.cacheKey(monday), result.periods)
            var raw = rawByWeek
            raw[monday] = result.periods
            rawByWeek = raw
            AppState.updateMaster(result.masterData)
            rebuild()
            AppState.updateCover()
        })
    }

    function goTo(date) {
        anchor = TT.anchorFor(date, viewDays, AppState.timeGrid)
        refresh()
    }

    function shift(direction) {
        anchor = TT.shiftAnchor(anchor, direction, viewDays, AppState.timeGrid)
        refresh()
    }

    function headerTitle() {
        if (dates.length === 0)
            return ""
        if (viewDays === 0)
            return qsTr("Week %1").arg(TT.weekNumber(dates[0]))
        return Qt.formatDate(TT.parseDate(dates[0]), "ddd d.M.")
    }

    function pickDate() {
        var dialog = pageStack.push("Sailfish.Silica.DatePickerDialog", {
            date: TT.parseDate(page.dates.length > 0 ? page.dates[0] : TT.today())
        })
        dialog.accepted.connect(function () { page.goTo(TT.fmtDate(dialog.date)) })
    }

    function headerDescription() {
        if (dates.length === 0)
            return ""
        var first = Qt.formatDate(TT.parseDate(dates[0]), "d.M.")
        var last = Qt.formatDate(TT.parseDate(dates[dates.length - 1]), "d.M.")
        return dates.length > 1 ? first + " – " + last : AppState.profile.displayName
    }

    Component.onCompleted: goTo(TT.today())

    // Changing the setting wins over a temporary day/week choice
    onSettingDaysChanged: dayOverride = -1

    // Switching between week and day view keeps today (or the first visible day)
    onViewDaysChanged: {
        if (anchor === "" || suppressModeChange)
            return
        goTo(dates.indexOf(TT.today()) >= 0 ? TT.today() : dates[0])
    }

    function setMode(days, date) {
        suppressModeChange = true
        dayOverride = days
        suppressModeChange = false
        goTo(date)
    }

    Connections {
        target: AppState
        // Settings that change what is shown (hide cancelled, merge, ...)
        onValuesChanged: page.rebuild()
    }

    // The app was reopened after midnight / a long time
    Connections {
        target: Qt.application
        onStateChanged: {
            if (Qt.application.state === Qt.ApplicationActive && page.status === PageStatus.Active)
                page.refresh()
        }
    }

    // ------------------------------------------------------------------- UI

    SilicaFlickable {
        id: flick
        anchors.fill: parent
        contentHeight: header.height + column.height

        PullDownMenu {
            MenuItem {
                text: qsTr("Settings")
                onClicked: pageStack.push(Qt.resolvedUrl("SettingsPage.qml"))
            }
            MenuItem {
                text: qsTr("Homework, exams, absences")
                onClicked: pageStack.push(Qt.resolvedUrl("InfoCenterPage.qml"))
            }
            MenuItem {
                text: page.viewDays === 0 ? qsTr("Day view") : qsTr("Week view")
                onClicked: {
                    var date = page.dates.indexOf(TT.today()) >= 0 ? TT.today() : page.dates[0]
                    page.setMode(page.viewDays === 0 ? 1 : 0, date)
                }
            }
            // one of the two; the title opens the date picker at any time
            MenuItem {
                text: qsTr("Go to date")
                visible: page.dates.indexOf(TT.today()) >= 0
                onClicked: page.pickDate()
            }
            MenuItem {
                text: qsTr("Today")
                visible: page.dates.indexOf(TT.today()) < 0
                onClicked: page.goTo(TT.today())
            }
        }

        PushUpMenu {
            MenuItem {
                text: qsTr("Refresh")
                onClicked: page.refresh()
            }
        }

        // Kept out of the column and above the ViewPlaceholder: while "No lessons"
        // shows, the placeholder's pulley hint is a touch area over the whole page,
        // which took the taps on the arrows and only peeked the pull-down menu.
        Item {
            id: header
            z: 1
            width: parent.width
            height: pageHeader.height

            BackgroundItem {
                anchors {
                    left: next.right
                    right: parent.right
                }
                height: parent.height
                onClicked: page.pickDate()
            }
            PageHeader {
                id: pageHeader
                title: page.headerTitle()
                description: page.busy ? qsTr("Updating…") : page.headerDescription()
            }
            IconButton {
                id: previous
                anchors {
                    left: parent.left
                    leftMargin: Theme.horizontalPageMargin - Theme.paddingMedium
                    verticalCenter: parent.verticalCenter
                }
                icon.source: "image://theme/icon-m-left"
                onClicked: page.shift(-1)
            }
            IconButton {
                id: next
                anchors {
                    left: previous.right
                    verticalCenter: parent.verticalCenter
                }
                icon.source: "image://theme/icon-m-right"
                onClicked: page.shift(1)
            }
        }

        Column {
            id: column
            y: header.height
            width: parent.width

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                visible: page.error !== ""
                wrapMode: Text.WordWrap
                color: Theme.errorColor
                font.pixelSize: Theme.fontSizeSmall
                text: page.error + (page.items.length > 0 ? " " + qsTr("Showing saved data.") : "")
            }

            WeekView {
                width: parent.width
                flickable: flick
                dates: page.dates
                items: page.items
                units: page.units
                startMin: page.startMin
                endMin: page.endMin
                onDayClicked: page.setMode(1, date)
                onSwiped: page.shift(direction)
                onGroupClicked: pageStack.push(Qt.resolvedUrl("GroupPage.qml"), {group: group})
                onPeriodClicked: pageStack.push(Qt.resolvedUrl("PeriodPage.qml"), {period: period})
            }
        }

        ViewPlaceholder {
            enabled: !page.busy && page.items.length === 0 && page.error === ""
            text: qsTr("No lessons")
            hintText: qsTr("Nothing is scheduled in this period.")
        }

        VerticalScrollDecorator {}
    }

    BusyIndicator {
        anchors.centerIn: parent
        size: BusyIndicatorSize.Large
        running: page.busy && page.items.length === 0
    }
}
