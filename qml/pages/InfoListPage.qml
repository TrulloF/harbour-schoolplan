import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"
import "../js/Untis.js" as Untis
import "../js/Timetable.js" as TT

// One list for homework, exams, absences and messages of the day.
Page {
    id: page

    property string kind: "homework"
    property bool busy: false
    property string error: ""
    property int token: 0

    ListModel {
        id: listModel
    }

    function titleOf() {
        switch (kind) {
        case "homework": return qsTr("Homework")
        case "exams": return qsTr("Exams")
        case "absences": return qsTr("Absences")
        default: return qsTr("Messages of the day")
        }
    }

    function dateText(date) {
        return Qt.formatDate(TT.parseDate(date), Qt.DefaultLocaleLongDate)
    }

    function timeText(dateTime) {
        var p = TT.parseDateTime(dateTime)
        return p ? Qt.formatDate(TT.parseDate(p.date), Qt.DefaultLocaleShortDate) + "  " + TT.minutesToStr(p.minutes) : ""
    }

    function subjectName(id) {
        var s = AppState.lookup.SUBJECT[id]
        return s ? (s.longName || s.name) : ""
    }

    function add(group, title, subtitle, body, done) {
        listModel.append({group: group, title: title, subtitle: subtitle, body: body, done: !!done})
    }

    function load() {
        var myToken = ++token
        var profile = AppState.profile
        var today = TT.today()
        busy = true
        error = ""
        listModel.clear()

        var done = function (err, result, fill) {
            if (myToken !== token)
                return
            busy = false
            if (err) {
                error = AppState.errorText(err)
                return
            }
            fill(result)
        }

        if (kind === "homework") {
            Untis.getHomework(profile, TT.addDays(today, -14), TT.addDays(today, 60), function (err, result) {
                done(err, result, function (r) {
                    var list = (r.homeWorks || []).slice()
                    list.sort(function (a, b) { return a.endDate < b.endDate ? -1 : a.endDate > b.endDate ? 1 : 0 })
                    var lessons = r.lessonsById || {}
                    for (var i = 0; i < list.length; ++i) {
                        var hw = list[i]
                        var lesson = lessons[hw.lessonId]
                        var subject = lesson ? page.subjectName(lesson.subjectId) : ""
                        page.add(page.dateText(hw.endDate), subject !== "" ? subject : qsTr("Homework"),
                                 qsTr("Due %1").arg(page.dateText(hw.endDate)),
                                 hw.text + (hw.remark ? "\n" + hw.remark : ""), hw.completed)
                    }
                })
            })
        } else if (kind === "exams") {
            Untis.getExams(profile, TT.addDays(today, -30), TT.addDays(today, 180), function (err, result) {
                done(err, result, function (r) {
                    var list = (r.exams || []).slice()
                    list.sort(function (a, b) { return a.startDateTime < b.startDateTime ? -1 : 1 })
                    for (var i = 0; i < list.length; ++i) {
                        var e = list[i]
                        var subject = page.subjectName(e.subjectId)
                        var start = TT.parseDateTime(e.startDateTime)
                        var end = TT.parseDateTime(e.endDateTime)
                        page.add(start ? page.dateText(start.date) : "",
                                 (subject !== "" ? subject : qsTr("Exam")) + (e.name ? " – " + e.name : ""),
                                 start && end ? TT.minutesToStr(start.minutes) + " – " + TT.minutesToStr(end.minutes) : "",
                                 e.text || "", false)
                    }
                })
            })
        } else if (kind === "absences") {
            Untis.getAbsences(profile, TT.addDays(today, -120), today, function (err, result) {
                done(err, result, function (r) {
                    var list = (r.absences || []).slice()
                    list.sort(function (a, b) { return a.startDateTime < b.startDateTime ? 1 : -1 })
                    for (var i = 0; i < list.length; ++i) {
                        var a = list[i]
                        var start = TT.parseDateTime(a.startDateTime)
                        page.add(start ? page.dateText(start.date) : "",
                                 a.absenceReason || qsTr("Absence"),
                                 page.timeText(a.startDateTime) + " – " + page.timeText(a.endDateTime),
                                 (a.excused ? qsTr("Excused") : qsTr("Not excused")) + (a.text ? "\n" + a.text : ""),
                                 a.excused)
                    }
                })
            })
        } else {
            Untis.getMessages(profile, today, function (err, result) {
                done(err, result, function (r) {
                    var list = r.messages || []
                    for (var i = 0; i < list.length; ++i) {
                        var m = list[i]
                        var body = Untis.stripHtml(m.body)
                        var atts = m.attachments || []
                        for (var k = 0; k < atts.length; ++k)
                            body += "\n" + atts[k].name + ": " + atts[k].url
                        page.add("", m.subject, "", body, false)
                    }
                })
            })
        }
    }

    Component.onCompleted: load()

    SilicaListView {
        anchors.fill: parent
        model: listModel

        PullDownMenu {
            MenuItem {
                text: qsTr("Refresh")
                onClicked: page.load()
            }
        }

        header: PageHeader {
            title: page.titleOf()
        }

        section {
            property: "group"
            delegate: SectionHeader {
                text: section
            }
        }

        delegate: Column {
            x: Theme.horizontalPageMargin
            width: ListView.view.width - 2 * Theme.horizontalPageMargin
            spacing: Theme.paddingSmall / 2
            opacity: model.done ? 0.6 : 1.0

            Label {
                width: parent.width
                wrapMode: Text.WordWrap
                color: Theme.highlightColor
                text: model.title
            }
            Label {
                width: parent.width
                visible: text !== ""
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
                text: model.subtitle
                wrapMode: Text.WordWrap
            }
            Label {
                width: parent.width
                visible: text !== ""
                wrapMode: Text.WordWrap
                font.pixelSize: Theme.fontSizeSmall
                text: model.body
            }
            Item {
                width: 1
                height: Theme.paddingLarge
            }
        }

        ViewPlaceholder {
            enabled: !page.busy && listModel.count === 0
            text: page.error !== "" ? page.error : qsTr("Nothing to show")
        }

        BusyIndicator {
            anchors.centerIn: parent
            size: BusyIndicatorSize.Large
            running: page.busy
        }

        VerticalScrollDecorator {}
    }
}
