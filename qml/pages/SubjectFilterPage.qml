import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"

// Personal timetable: choose which subjects and groups appear.
// A class account lists the lessons of every group of the class; switch off
// what you do not attend.
Page {
    id: page

    // Subjects of the saved weeks. Read once when the page opens.
    property var subjects: AppState.knownSubjects()

    function setAll(hidden) {
        var ids = []
        if (hidden)
            for (var i = 0; i < subjects.length; ++i)
                ids.push(subjects[i].id)
        AppState.setHiddenSubjects(ids)
    }

    SilicaListView {
        anchors.fill: parent
        model: page.subjects

        PullDownMenu {
            MenuItem {
                text: qsTr("Hide all")
                onClicked: page.setAll(true)
            }
            MenuItem {
                text: qsTr("Show all")
                onClicked: page.setAll(false)
            }
        }

        header: Column {
            width: parent.width
            PageHeader {
                title: qsTr("Visible subjects")
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryColor
                text: qsTr("Switch off the subjects and groups you do not attend. Pull down for \"Hide all\" and then switch on only yours.")
            }
            Item {
                width: 1
                height: Theme.paddingMedium
            }
        }

        delegate: TextSwitch {
            // clicking only reports; the state comes from the settings
            automaticCheck: false
            checked: !AppState.isSubjectHidden(modelData.id)
            text: modelData.name
            description: modelData.longName
            onClicked: AppState.setSubjectHidden(modelData.id, checked)
        }

        ViewPlaceholder {
            enabled: page.subjects.length === 0
            text: qsTr("No subjects yet")
            hintText: qsTr("Open the timetable once while online.")
        }

        VerticalScrollDecorator {}
    }
}
