import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"

CoverBackground {
    Column {
        anchors {
            left: parent.left
            right: parent.right
            margins: Theme.paddingLarge
            verticalCenter: parent.verticalCenter
        }
        spacing: Theme.paddingSmall

        Label {
            width: parent.width
            visible: AppState.loggedIn
            text: AppState.coverTitle
            font.pixelSize: Theme.fontSizeLarge
            color: Theme.highlightColor
            wrapMode: Text.WordWrap
            maximumLineCount: 3
        }
        Label {
            width: parent.width
            visible: AppState.loggedIn
            text: AppState.coverDetail
            color: Theme.secondaryColor
        }
        Label {
            width: parent.width
            visible: !AppState.loggedIn
            text: qsTr("School Plan")
            font.pixelSize: Theme.fontSizeLarge
            color: Theme.highlightColor
        }
    }

    // The cover uses the saved week only, never the network.
    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: AppState.updateCover()
    }
}
