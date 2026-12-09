import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"
import "../js/Timetable.js" as TT

Page {
    id: page
    allowedOrientations: Orientation.All

    property var period

    function names(list, longNames) {
        var out = []
        for (var i = 0; i < list.length; ++i) {
            var e = list[i]
            var name = longNames ? e.long : e.short
            if (e.removed)
                out.push(qsTr("%1 (cancelled)").arg(longNames ? e.orgLong : e.orgShort))
            else if (name === "")
                continue
            else if (e.changed)
                out.push(qsTr("%1 (instead of %2)").arg(name).arg(longNames ? e.orgLong : e.orgShort))
            else
                out.push(name)
        }
        return out.join("\n")
    }

    function stateText() {
        if (period.isExam)
            return qsTr("Exam")
        if (period.isCancelled)
            return qsTr("Cancelled")
        if (period.isIrregularState || period.hasChange)
            return qsTr("Changed")
        return ""
    }

    function dateText() {
        return Qt.formatDate(TT.parseDate(period.date), Qt.DefaultLocaleLongDate)
    }

    function timeText() {
        return TT.minutesToStr(period.start) + " – " + TT.minutesToStr(period.end)
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width

            PageHeader {
                title: page.names(page.period.subjects, true).replace(/\n/g, ", ") || page.period.title
                description: page.timeText()
            }

            DetailItem {
                label: qsTr("Date")
                value: page.dateText()
            }
            DetailItem {
                visible: page.stateText() !== ""
                label: qsTr("Status")
                value: page.stateText()
            }
            DetailItem {
                visible: value !== ""
                label: qsTr("Teacher")
                value: page.names(page.period.teachers, true)
            }
            DetailItem {
                visible: value !== ""
                label: qsTr("Room")
                value: page.names(page.period.rooms, true)
            }
            DetailItem {
                visible: value !== ""
                label: qsTr("Class")
                value: page.names(page.period.classes, false)
            }

            // --- texts entered by the school ---
            SectionHeader {
                visible: page.period.textSubstitution !== ""
                text: qsTr("Substitution")
            }
            Label {
                visible: text !== ""
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                text: page.period.textSubstitution
            }

            SectionHeader {
                visible: page.period.textLesson !== ""
                text: qsTr("Lesson topic")
            }
            Label {
                visible: text !== ""
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                text: page.period.textLesson
            }

            SectionHeader {
                visible: page.period.textInfo !== ""
                text: qsTr("Information")
            }
            Label {
                visible: text !== ""
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                text: page.period.textInfo
            }

            // --- exam ---
            SectionHeader {
                visible: page.period.exam !== null
                text: qsTr("Exam")
            }
            Label {
                visible: page.period.exam !== null
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                text: page.period.exam ? (page.period.exam.name + (page.period.exam.text !== "" ? "\n" + page.period.exam.text : "")) : ""
            }

            // --- homework ---
            SectionHeader {
                visible: page.period.homeWorks.length > 0
                text: qsTr("Homework")
            }
            Repeater {
                model: page.period.homeWorks
                delegate: Column {
                    x: Theme.horizontalPageMargin
                    width: column.width - 2 * Theme.horizontalPageMargin
                    spacing: Theme.paddingSmall
                    Label {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        opacity: modelData.completed ? 0.6 : 1.0
                        font.strikeout: modelData.completed
                        text: modelData.text
                    }
                    Label {
                        width: parent.width
                        visible: modelData.due !== ""
                        font.pixelSize: Theme.fontSizeExtraSmall
                        color: Theme.secondaryColor
                        text: qsTr("Due %1").arg(Qt.formatDate(TT.parseDate(modelData.due), Qt.DefaultLocaleShortDate))
                    }
                    Item {
                        width: 1
                        height: Theme.paddingMedium
                    }
                }
            }

            Button {
                visible: page.period.subjects.length > 0 && page.period.subjects[0].id !== 0
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Hide this subject")
                onClicked: {
                    for (var i = 0; i < page.period.subjects.length; ++i)
                        AppState.setSubjectHidden(page.period.subjects[i].id, true)
                    pageStack.pop()
                }
            }

            Button {
                visible: page.period.onlineLink !== ""
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Open online lesson")
                onClicked: Qt.openUrlExternally(page.period.onlineLink)
            }
        }

        VerticalScrollDecorator {}
    }
}
