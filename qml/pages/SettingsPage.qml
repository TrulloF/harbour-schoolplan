import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"

Page {
    id: page
    allowedOrientations: Orientation.All

    RemorsePopup {
        id: remorse
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("About School Plan")
                onClicked: pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
            }
        }

        Column {
            id: column
            width: parent.width

            PageHeader {
                title: qsTr("Settings")
            }

            // ------------------------------------------------------ timetable
            SectionHeader {
                text: qsTr("Timetable")
            }

            ComboBox {
                id: daysBox
                width: parent.width
                label: qsTr("Days shown")
                currentIndex: AppState.get("viewDays")
                menu: ContextMenu {
                    MenuItem { text: qsTr("Whole week") }
                    MenuItem { text: qsTr("1 day") }
                    MenuItem { text: qsTr("2 days") }
                    MenuItem { text: qsTr("3 days") }
                    MenuItem { text: qsTr("4 days") }
                }
                onCurrentIndexChanged: {
                    if (currentIndex !== AppState.get("viewDays"))
                        AppState.set("viewDays", currentIndex)
                }
            }

            Slider {
                width: parent.width
                label: qsTr("Lesson height")
                minimumValue: 0.6
                maximumValue: 2.0
                stepSize: 0.05
                value: AppState.get("hourScale")
                valueText: Math.round(value * 100) + "%"
                onValueChanged: if (Math.abs(value - AppState.get("hourScale")) > 0.001) AppState.set("hourScale", value)
            }

            Slider {
                width: parent.width
                visible: AppState.maxHours > 1
                label: qsTr("First hour shown")
                minimumValue: 1
                maximumValue: Math.max(2, AppState.maxHours)
                stepSize: 1
                value: AppState.get("hourFirst")
                valueText: Math.round(value)
                onValueChanged: if (Math.round(value) !== AppState.get("hourFirst")) AppState.setHourFirst(Math.round(value))
            }
            Slider {
                width: parent.width
                visible: AppState.maxHours > 1
                label: qsTr("Last hour shown")
                minimumValue: 1
                maximumValue: Math.max(2, AppState.maxHours)
                stepSize: 1
                value: AppState.effectiveHourLast()
                valueText: Math.round(value)
                onValueChanged: if (Math.round(value) !== AppState.effectiveHourLast()) AppState.setHourLast(Math.round(value))
            }
            SettingSwitch {
                key: "resetHourNumbers"
                text: qsTr("Reset lesson numbering")
                description: qsTr("Number the shown hours starting at 1")
            }

            SettingSwitch {
                key: "groupOverlaps"
                text: qsTr("Group parallel lessons")
                description: qsTr("Show many simultaneous lessons as one block")
            }
            Slider {
                width: parent.width
                visible: AppState.get("groupOverlaps")
                label: qsTr("Group from")
                minimumValue: 3
                maximumValue: 10
                stepSize: 1
                value: AppState.get("groupThreshold")
                valueText: qsTr("%1 lessons").arg(Math.round(value))
                onValueChanged: if (Math.round(value) !== AppState.get("groupThreshold")) AppState.set("groupThreshold", Math.round(value))
            }
            ValueButton {
                label: qsTr("Visible subjects")
                value: AppState.hiddenSubjectIds().length > 0 ? qsTr("%1 hidden").arg(AppState.hiddenSubjectIds().length) : qsTr("All")
                description: qsTr("Hide subjects and groups you do not attend")
                onClicked: pageStack.push(Qt.resolvedUrl("SubjectFilterPage.qml"))
            }
            SettingSwitch {
                key: "hideCancelled"
                text: qsTr("Hide cancelled lessons")
            }
            SettingSwitch {
                key: "mergeLessons"
                text: qsTr("Join double lessons")
                description: qsTr("Show consecutive identical lessons as one block")
            }
            SettingSwitch {
                key: "hideTimestamps"
                text: qsTr("Hide lesson numbers and times")
            }
            SettingSwitch {
                key: "boldName"
                text: qsTr("Bold subject name")
            }
            SettingSwitch {
                key: "centerInfo"
                text: qsTr("Centre text in lessons")
            }

            Slider {
                width: parent.width
                label: qsTr("Subject font size")
                minimumValue: 0.6
                maximumValue: 1.8
                stepSize: 0.05
                value: AppState.get("nameFontScale")
                valueText: Math.round(value * 100) + "%"
                onValueChanged: if (Math.abs(value - AppState.get("nameFontScale")) > 0.001) AppState.set("nameFontScale", value)
            }
            Slider {
                width: parent.width
                label: qsTr("Teacher / room font size")
                minimumValue: 0.6
                maximumValue: 1.8
                stepSize: 0.05
                value: AppState.get("infoFontScale")
                valueText: Math.round(value * 100) + "%"
                onValueChanged: if (Math.abs(value - AppState.get("infoFontScale")) > 0.001) AppState.set("infoFontScale", value)
            }
            Slider {
                width: parent.width
                label: qsTr("Corner radius")
                minimumValue: 0
                maximumValue: 16
                stepSize: 1
                value: AppState.get("cornerRadius")
                valueText: Math.round(value)
                onValueChanged: if (Math.abs(value - AppState.get("cornerRadius")) > 0.001) AppState.set("cornerRadius", Math.round(value))
            }

            // --------------------------------------------------------- colours
            SectionHeader {
                text: qsTr("Colours")
            }

            ColorRow {
                settingKey: "colorRegular"
                label: qsTr("Regular lessons")
                showAlpha: true
            }
            ColorRow {
                settingKey: "colorExam"
                label: qsTr("Exams")
                showAlpha: true
            }
            ColorRow {
                settingKey: "colorIrregular"
                label: qsTr("Changed lessons")
                description: qsTr("Substitutions, room or teacher changes")
                showAlpha: true
            }
            ColorRow {
                settingKey: "colorCancelled"
                label: qsTr("Cancelled lessons")
                showAlpha: true
            }
            ColorRow {
                settingKey: "colorPastDay"
                label: qsTr("Background of past days")
                showAlpha: true
            }
            ColorRow {
                settingKey: "colorFutureDay"
                label: qsTr("Background of future days")
                showAlpha: true
            }
            ColorRow {
                settingKey: "colorMarker"
                label: qsTr("Current time marker")
            }

            SectionHeader {
                text: qsTr("School colours")
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
                text: qsTr("Some schools define a colour for every subject. Use these instead of the colours above:")
            }
            SettingSwitch {
                key: "schoolColorRegular"
                text: qsTr("For regular lessons")
            }
            SettingSwitch {
                key: "schoolColorExam"
                text: qsTr("For exams")
            }
            SettingSwitch {
                key: "schoolColorIrregular"
                text: qsTr("For changed lessons")
            }
            SettingSwitch {
                key: "schoolColorCancelled"
                text: qsTr("For cancelled lessons")
            }

            Item {
                width: 1
                height: Theme.paddingMedium
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Reset colours")
                onClicked: remorse.execute(qsTr("Resetting colours"), function () { AppState.resetColors() })
            }

            // -------------------------------------------------------- account
            SectionHeader {
                text: qsTr("Account")
            }
            DetailItem {
                label: qsTr("Signed in as")
                value: AppState.profile ? AppState.profile.displayName : ""
            }
            DetailItem {
                label: qsTr("School")
                value: AppState.profile ? AppState.profile.schoolName : ""
            }
            Item {
                width: 1
                height: Theme.paddingMedium
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Sign out")
                onClicked: remorse.execute(qsTr("Signing out"), function () {
                    AppState.signOut()
                    pageStack.replaceAbove(null, Qt.resolvedUrl("LoginPage.qml"))
                })
            }
        }

        VerticalScrollDecorator {}
    }
}
