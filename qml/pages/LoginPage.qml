import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"
import "../js/Untis.js" as Untis

Page {
    id: page

    property var school: null           // {base, loginName, displayName}
    property bool busy: false
    property string error: ""
    property bool needToken: false

    readonly property bool canSignIn: !busy && school !== null
                                      && userField.text !== "" && passwordField.text !== ""

    function finish(err, result) {
        busy = false
        if (err) {
            if (err.code === Untis.ERR_SECOND_FACTOR)
                needToken = true
            error = AppState.errorText(err)
            return
        }
        var problem = AppState.signIn(result)
        if (problem) {
            error = qsTr("The access key could not be stored encrypted (Sailfish Secrets: %1).").arg(problem)
            return
        }
        pageStack.replaceAbove(null, Qt.resolvedUrl("TimetablePage.qml"))
    }

    function signIn() {
        if (!canSignIn)
            return
        error = ""
        busy = true
        Untis.login(school, userField.text.replace(/^\s+|\s+$/g, ""), passwordField.text,
                    needToken ? tokenField.text : "", finish)
    }

    function tryDemo() {
        error = ""
        busy = true
        Untis.loginAnonymous(Untis.demoSchool(), finish)
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width

            PageHeader {
                title: qsTr("Sign in")
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeSmall
                text: qsTr("Use the same user name and password as on the WebUntis website. No QR code is needed.")
            }

            Item {
                width: 1
                height: Theme.paddingLarge
            }

            ValueButton {
                label: qsTr("School")
                value: page.school ? page.school.displayName : qsTr("Choose…")
                enabled: !page.busy
                onClicked: pageStack.push(Qt.resolvedUrl("SchoolSearchPage.qml"), {
                    callback: function (s) { page.school = s }
                })
            }

            TextField {
                id: userField
                width: parent.width
                label: qsTr("User name")
                placeholderText: label
                enabled: !page.busy
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                EnterKey.iconSource: "image://theme/icon-m-enter-next"
                EnterKey.onClicked: passwordField.focus = true
            }

            PasswordField {
                id: passwordField
                width: parent.width
                label: qsTr("Password (or secret key)")
                placeholderText: qsTr("Password")
                enabled: !page.busy
                EnterKey.iconSource: page.needToken ? "image://theme/icon-m-enter-next"
                                                    : "image://theme/icon-m-enter-accept"
                EnterKey.onClicked: page.needToken ? tokenField.focus = true : page.signIn()
            }

            TextField {
                id: tokenField
                width: parent.width
                visible: page.needToken
                label: qsTr("Second factor code")
                placeholderText: label
                enabled: !page.busy
                inputMethodHints: Qt.ImhDigitsOnly
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.onClicked: page.signIn()
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                visible: page.error !== ""
                wrapMode: Text.WordWrap
                color: Theme.errorColor
                text: page.error
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Sign in")
                enabled: page.canSignIn
                onClicked: page.signIn()
            }

            BusyIndicator {
                anchors.horizontalCenter: parent.horizontalCenter
                size: BusyIndicatorSize.Medium
                running: page.busy
            }

            Item {
                width: 1
                height: Theme.paddingLarge
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
                text: qsTr("Your password is sent only to your school's WebUntis server and is not stored. The app keeps the access key the server returns, so you stay signed in. If your school uses Microsoft sign-in, enter the secret key of the QR code as password.")
            }

            Item {
                width: 1
                height: Theme.paddingMedium
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                preferredWidth: Theme.buttonWidthMedium
                text: qsTr("Try the demo")
                enabled: !page.busy
                onClicked: page.tryDemo()
            }
        }

        VerticalScrollDecorator {}
    }
}
