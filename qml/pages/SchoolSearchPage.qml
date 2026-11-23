import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"
import "../js/Untis.js" as Untis

Page {
    id: page

    // called with {base, loginName, displayName} when a school is picked
    property var callback

    property bool busy: false
    property string message: ""
    property int requestId: 0
    property string query: ""

    function pick(school) {
        if (callback)
            callback(school)
        pageStack.pop()
    }

    function search(text) {
        results.clear()
        message = ""
        if (text.length < 3) {
            busy = false
            if (text.length > 0)
                message = qsTr("Type at least 3 letters.")
            return
        }
        busy = true
        var id = ++requestId
        Untis.searchSchools(text, function (err, list) {
            if (id !== requestId)
                return
            busy = false
            if (err) {
                message = AppState.errorText(err)
                return
            }
            if (list.length === 0)
                message = qsTr("No school found. You can paste the WebUntis web address below.")
            for (var i = 0; i < list.length; ++i)
                results.append(list[i])
        })
    }

    function useAddress(text) {
        var school = Untis.parseWebUntisAddress(text)
        if (!school) {
            message = qsTr("This does not look like a WebUntis address. It must contain \"school=\".")
            return
        }
        pick(school)
    }

    Timer {
        id: searchTimer
        interval: 600
        onTriggered: page.search(page.query)
    }

    ListModel {
        id: results
    }

    SilicaListView {
        anchors.fill: parent
        model: results

        header: Column {
            width: parent.width

            PageHeader {
                title: qsTr("Find your school")
            }
            SearchField {
                width: parent.width
                placeholderText: qsTr("School name or city")
                inputMethodHints: Qt.ImhNoPredictiveText
                EnterKey.iconSource: "image://theme/icon-m-enter-close"
                EnterKey.onClicked: focus = false
                onTextChanged: {
                    page.query = text
                    searchTimer.restart()
                }
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                visible: text !== ""
                text: page.message
                wrapMode: Text.WordWrap
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeSmall
            }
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
                    text: model.displayName
                    truncationMode: TruncationMode.Fade
                    color: highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                Label {
                    width: parent.width
                    text: model.address
                    truncationMode: TruncationMode.Fade
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryColor
                }
            }
            onClicked: page.pick({base: model.base, loginName: model.loginName, displayName: model.displayName})
        }

        footer: Column {
            width: parent.width
            SectionHeader {
                text: qsTr("Not in the list?")
            }
            TextField {
                width: parent.width
                label: qsTr("WebUntis web address")
                placeholderText: "https://…webuntis.com/WebUntis/?school=…"
                inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoPredictiveText
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.onClicked: page.useAddress(text)
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
                text: qsTr("Open your school's WebUntis page in a browser and copy the address from the address bar.")
            }
        }

        BusyIndicator {
            anchors.centerIn: parent
            size: BusyIndicatorSize.Large
            running: page.busy
        }

        VerticalScrollDecorator {}
    }
}
