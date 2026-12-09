import QtQuick 2.0
import Sailfish.Silica 1.0
import "."
import "../js/Timetable.js" as TT

// Timetable grid: one column per date, lessons placed by time.
// Meant to sit inside a flickable (the page); `flickable` lets the day
// header stay visible while the grid scrolls.
Item {
    id: root

    property var dates: []              // ["2026-11-23", ...]
    property var items: []              // lesson items from Timetable.processPeriods
    property var units: []              // time axis [{label, start, end}]
    property int startMin: 8 * 60
    property int endMin: 16 * 60
    property Flickable flickable
    property bool showAxis: !AppState.get("hideTimestamps")

    property string todayStr: TT.today()
    property int nowMin: TT.nowMinutes()

    signal periodClicked(var period)
    signal dayClicked(string date)
    signal groupClicked(var group)
    signal swiped(int direction)        // +1 = next (finger moved left), -1 = previous

    // --- swipe detection, shared by every touch area of the grid ---
    // A mostly horizontal drag of more than ~1.5 cm. The surrounding flickable
    // only claims vertical drags, so horizontal ones stay with these areas.
    property real swipeStartX: 0
    property real swipeStartY: 0
    property bool didSwipe: false

    function swipeBegin(area, mouse) {
        var p = area.mapToItem(root, mouse.x, mouse.y)
        swipeStartX = p.x
        swipeStartY = p.y
        didSwipe = false
    }

    function swipeUpdate(area, mouse) {
        if (didSwipe)
            return
        var p = area.mapToItem(root, mouse.x, mouse.y)
        var dx = p.x - swipeStartX
        var dy = p.y - swipeStartY
        if (Math.abs(dx) > Theme.itemSizeSmall && Math.abs(dx) > 2 * Math.abs(dy)) {
            didSwipe = true
            swiped(dx < 0 ? 1 : -1)
        }
    }

    readonly property real pxPerMin: Theme.pixelRatio * 1.9 * AppState.get("hourScale")
    readonly property real axisWidth: showAxis ? Theme.itemSizeExtraSmall * 0.95 : 0
    readonly property real colWidth: dates.length > 0 ? (width - axisWidth) / dates.length : width
    readonly property real headerHeight: Theme.itemSizeExtraSmall
    readonly property real gridHeight: (endMin - startMin) * pxPerMin
    readonly property int todayIndex: dates.indexOf(todayStr)
    readonly property real boxPadding: Theme.pixelRatio * 2

    height: headerHeight + gridHeight
    clip: true                          // lessons cut by the hour range stay inside

    function dayName(date) {
        return Qt.locale().dayName((TT.dowOf(date) + 1) % 7, Locale.ShortFormat)
    }

    function dayNumber(date) {
        return Qt.formatDate(TT.parseDate(date), "d.M.")
    }

    // Names of changed lessons are bold, removed ones are struck through.
    function escapeHtml(s) {
        return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    function infoText(list) {
        var parts = []
        for (var i = 0; i < list.length; ++i) {
            var e = list[i]
            if (e.removed)
                parts.push("<s>" + escapeHtml(e.orgShort) + "</s>")
            else if (e.short === "")
                continue
            else if (e.changed)
                parts.push("<b>" + escapeHtml(e.short) + "</b>")
            else
                parts.push(escapeHtml(e.short))
        }
        return parts.join(", ")
    }

    Timer {
        interval: 30000
        repeat: true
        running: root.visible
        onTriggered: {
            root.nowMin = TT.nowMinutes()
            root.todayStr = TT.today()
        }
    }

    // ------------------------------------------- swipe area (empty grid parts)

    MouseArea {
        id: backgroundTouch
        anchors.fill: parent
        onPressed: root.swipeBegin(backgroundTouch, mouse)
        onPositionChanged: root.swipeUpdate(backgroundTouch, mouse)
    }

    // ------------------------------------------------------- day backgrounds

    Repeater {
        model: root.dates
        delegate: Rectangle {
            x: root.axisWidth + index * root.colWidth
            y: root.headerHeight
            width: root.colWidth
            height: root.gridHeight
            color: modelData < root.todayStr ? AppState.get("colorPastDay")
                 : modelData > root.todayStr ? AppState.get("colorFutureDay")
                 : "transparent"
        }
    }

    // ------------------------------------------------------ unit separators

    Repeater {
        model: root.units
        delegate: Rectangle {
            x: root.axisWidth
            y: root.headerHeight + (modelData.start - root.startMin) * root.pxPerMin
            width: root.width - root.axisWidth
            height: 1
            color: Theme.rgba(Theme.primaryColor, 0.12)
        }
    }

    // ------------------------------------------------------------- time axis

    Repeater {
        model: root.showAxis ? root.units : []
        delegate: Column {
            x: Theme.paddingSmall / 2
            y: root.headerHeight + (modelData.start - root.startMin) * root.pxPerMin + Theme.paddingSmall / 2
            width: root.axisWidth - Theme.paddingSmall
            Label {
                width: parent.width
                text: modelData.label
                font.pixelSize: Theme.fontSizeSmall
                font.bold: true
                color: Theme.highlightColor
                horizontalAlignment: Text.AlignHCenter
            }
            Label {
                width: parent.width
                text: TT.minutesToStr(modelData.start)
                font.pixelSize: Theme.fontSizeTiny * 0.8
                color: Theme.secondaryColor
                horizontalAlignment: Text.AlignHCenter
                visible: (modelData.end - modelData.start) * root.pxPerMin > Theme.fontSizeSmall * 3
            }
        }
    }

    // --------------------------------------------------------------- lessons

    // Own item so that lessons cut by the hour range are clipped at the grid
    // edge and do not reach into the day header.
    Item {
        y: root.headerHeight
        width: root.width
        height: root.gridHeight
        clip: true

    Repeater {
        model: root.items
        delegate: Rectangle {
            id: box

            property var p: modelData
            property int dayIndex: root.dates.indexOf(p.date)
            property int cols: p.cols > 0 ? p.cols : 1
            property var colors: AppState.lessonColors(p)
            property real pad: root.boxPadding
            property real nameScale: AppState.get("nameFontScale")
            property real infoScale: AppState.get("infoFontScale")

            visible: dayIndex >= 0
            x: root.axisWidth + dayIndex * root.colWidth + (p.col / cols) * root.colWidth + pad
            y: (p.start - root.startMin) * root.pxPerMin + pad
            width: (root.colWidth / cols) * (p.span > 0 ? p.span : 1) - 2 * pad
            height: (p.end - p.start) * root.pxPerMin - 2 * pad
            radius: AppState.get("cornerRadius") * Theme.pixelRatio
            color: colors.back
            opacity: touch.pressed ? 0.7 : 1.0
            clip: true

            Column {
                anchors {
                    fill: parent
                    leftMargin: Theme.paddingSmall / 2
                    rightMargin: Theme.paddingSmall / 2
                    topMargin: Theme.paddingSmall / 4
                }

                Label {
                    id: nameLabel
                    width: parent.width
                    text: box.p.isGroup ? qsTr("%1 lessons").arg(box.p.members.length) : box.p.title
                    color: box.colors.fore
                    font.pixelSize: Theme.fontSizeExtraSmall * box.nameScale
                    font.bold: AppState.get("boldName")
                    font.strikeout: box.colors.strike
                    horizontalAlignment: AppState.get("centerInfo") ? Text.AlignHCenter : Text.AlignLeft
                    truncationMode: TruncationMode.Fade
                }
                Label {
                    id: topLabel
                    width: parent.width
                    text: box.p.isGroup ? root.escapeHtml(box.p.summary) : root.infoText(box.p.teachers)
                    textFormat: Text.StyledText
                    color: box.colors.fore
                    font.pixelSize: Theme.fontSizeTiny * box.infoScale
                    horizontalAlignment: nameLabel.horizontalAlignment
                    truncationMode: TruncationMode.Fade
                    visible: text !== "" && box.height >= nameLabel.height + implicitHeight + Theme.paddingSmall
                }
                Label {
                    id: bottomLabel
                    width: parent.width
                    text: box.p.isGroup ? "" : root.infoText(box.p.rooms)
                    textFormat: Text.StyledText
                    color: box.colors.fore
                    font.pixelSize: Theme.fontSizeTiny * box.infoScale
                    horizontalAlignment: nameLabel.horizontalAlignment
                    truncationMode: TruncationMode.Fade
                    visible: text !== "" && box.height >= nameLabel.height + (topLabel.visible ? topLabel.height : 0)
                                            + implicitHeight + Theme.paddingSmall
                }
            }

            // small dot: lesson has homework or an exam
            Rectangle {
                visible: box.p.homeWorks.length > 0 || box.p.exam !== null
                anchors { top: parent.top; right: parent.right; margins: Theme.paddingSmall / 2 }
                width: Theme.paddingSmall
                height: width
                radius: width / 2
                color: box.colors.fore
            }

            MouseArea {
                id: touch
                anchors.fill: parent
                onPressed: root.swipeBegin(touch, mouse)
                onPositionChanged: root.swipeUpdate(touch, mouse)
                onClicked: {
                    if (root.didSwipe)
                        return
                    if (box.p.isGroup)
                        root.groupClicked(box.p)
                    else
                        root.periodClicked(box.p)
                }
            }
        }
    }

    }

    // ---------------------------------------------------------- time marker

    Rectangle {
        visible: root.todayIndex >= 0 && root.nowMin >= root.startMin && root.nowMin <= root.endMin
        x: root.axisWidth + root.todayIndex * root.colWidth
        y: root.headerHeight + (root.nowMin - root.startMin) * root.pxPerMin - height / 2
        width: root.colWidth
        height: Math.max(2, Theme.pixelRatio * 2)
        color: AppState.markerColor()

        Rectangle {
            width: Theme.paddingMedium
            height: width
            radius: width / 2
            x: -width / 2
            y: (parent.height - height) / 2
            color: parent.color
        }
    }

    // ------------------------------------------------- sticky day header

    Rectangle {
        id: header
        z: 5
        width: root.width
        height: root.headerHeight
        y: root.flickable ? Math.min(root.gridHeight, Math.max(0, root.flickable.contentY - root.y)) : 0
        color: Theme.rgba(Theme.overlayBackgroundColor, 0.92)

        Repeater {
            model: root.dates
            delegate: Item {
                x: root.axisWidth + index * root.colWidth
                width: root.colWidth
                height: header.height

                Rectangle {
                    anchors.fill: parent
                    color: Theme.rgba(Theme.highlightBackgroundColor, 0.25)
                    visible: modelData === root.todayStr
                }
                MouseArea {
                    id: dayTouch
                    anchors.fill: parent
                    onPressed: root.swipeBegin(dayTouch, mouse)
                    onPositionChanged: root.swipeUpdate(dayTouch, mouse)
                    onClicked: if (!root.didSwipe && root.dates.length > 1) root.dayClicked(modelData)
                }
                Column {
                    anchors.centerIn: parent
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.dayName(modelData)
                        font.pixelSize: Theme.fontSizeExtraSmall
                        font.bold: true
                        color: modelData === root.todayStr ? Theme.highlightColor : Theme.primaryColor
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.dayNumber(modelData)
                        font.pixelSize: Theme.fontSizeTiny
                        color: Theme.secondaryColor
                    }
                }
            }
        }
    }
}
