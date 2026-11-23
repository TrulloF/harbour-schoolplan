import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"

Page {
    id: page

    ListModel {
        id: entries
        ListElement { kind: "homework" }
        ListElement { kind: "exams" }
        ListElement { kind: "absences" }
        ListElement { kind: "messages" }
    }

    function titleOf(kind) {
        switch (kind) {
        case "homework": return qsTr("Homework")
        case "exams": return qsTr("Exams")
        case "absences": return qsTr("Absences")
        default: return qsTr("Messages of the day")
        }
    }

    function hintOf(kind) {
        switch (kind) {
        case "homework": return qsTr("Due in the next weeks")
        case "exams": return qsTr("Upcoming and recent exams")
        case "absences": return qsTr("Your recorded absences")
        default: return qsTr("Announcements from your school")
        }
    }

    SilicaListView {
        anchors.fill: parent
        model: entries

        header: PageHeader {
            title: qsTr("Info center")
        }

        delegate: BackgroundItem {
            height: Theme.itemSizeMedium
            Column {
                anchors {
                    left: parent.left
                    leftMargin: Theme.horizontalPageMargin
                    right: parent.right
                    rightMargin: Theme.horizontalPageMargin
                    verticalCenter: parent.verticalCenter
                }
                Label {
                    width: parent.width
                    text: page.titleOf(model.kind)
                    color: highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                Label {
                    width: parent.width
                    text: page.hintOf(model.kind)
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                }
            }
            onClicked: pageStack.push(Qt.resolvedUrl("InfoListPage.qml"), {kind: model.kind})
        }

        VerticalScrollDecorator {}
    }
}
