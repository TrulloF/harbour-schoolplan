import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"
import "../js/Timetable.js" as TT

// The lessons that a group block in the timetable stands for.
Page {
    id: page
    allowedOrientations: Orientation.All

    property var group

    function names(list) {
        var out = []
        for (var i = 0; i < list.length; ++i)
            if (list[i].short !== "")
                out.push(list[i].short)
        return out.join(", ")
    }

    SilicaListView {
        anchors.fill: parent
        model: page.group.members

        header: PageHeader {
            title: qsTr("%1 lessons").arg(page.group.members.length)
            description: Qt.formatDate(TT.parseDate(page.group.date), Qt.DefaultLocaleLongDate)
                         + "  " + TT.minutesToStr(page.group.start) + " – " + TT.minutesToStr(page.group.end)
        }

        delegate: BackgroundItem {
            height: Math.max(Theme.itemSizeMedium, content.height + Theme.paddingMedium * 2)

            Column {
                id: content
                anchors {
                    left: parent.left
                    leftMargin: Theme.horizontalPageMargin
                    right: parent.right
                    rightMargin: Theme.horizontalPageMargin
                    verticalCenter: parent.verticalCenter
                }
                Label {
                    width: parent.width
                    text: modelData.title + (modelData.subjects.length > 0 && modelData.subjects[0].long !== "" && modelData.subjects[0].long !== modelData.title ? "  –  " + modelData.subjects[0].long : "")
                    truncationMode: TruncationMode.Fade
                    font.strikeout: modelData.isCancelled
                    color: highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                Label {
                    width: parent.width
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                    truncationMode: TruncationMode.Fade
                    text: TT.minutesToStr(modelData.start) + " – " + TT.minutesToStr(modelData.end)
                          + (page.names(modelData.teachers) !== "" ? "  ·  " + page.names(modelData.teachers) : "")
                          + (page.names(modelData.rooms) !== "" ? "  ·  " + page.names(modelData.rooms) : "")
                }
                Label {
                    width: parent.width
                    visible: text !== ""
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.highlightColor
                    text: modelData.isCancelled ? qsTr("Cancelled") : (modelData.hasChange ? qsTr("Changed") : "")
                }
            }

            onClicked: pageStack.push(Qt.resolvedUrl("PeriodPage.qml"), {period: modelData})
        }

        VerticalScrollDecorator {}
    }
}
