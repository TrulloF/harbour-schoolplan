import QtQuick 2.0
import Sailfish.Silica 1.0
import "."

// One colour setting: label + swatch; tapping opens the colour dialog.
BackgroundItem {
    id: row

    property string settingKey
    property string label
    property bool showAlpha: false
    property string description

    readonly property string stored: AppState.get(settingKey)
    // "" stands for the theme colour (marker)
    readonly property color shown: stored === "" ? Theme.highlightColor : stored

    width: parent.width
    height: Math.max(Theme.itemSizeMedium, textColumn.height + Theme.paddingMedium * 2)

    Column {
        id: textColumn
        anchors {
            left: parent.left
            leftMargin: Theme.horizontalPageMargin
            right: swatch.left
            rightMargin: Theme.paddingMedium
            verticalCenter: parent.verticalCenter
        }
        Label {
            width: parent.width
            text: row.label
            color: row.highlighted ? Theme.highlightColor : Theme.primaryColor
            wrapMode: Text.WordWrap
        }
        Label {
            width: parent.width
            visible: text !== ""
            text: row.description
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Theme.secondaryColor
            wrapMode: Text.WordWrap
        }
    }

    Item {
        id: swatch
        anchors {
            right: parent.right
            rightMargin: Theme.horizontalPageMargin
            verticalCenter: parent.verticalCenter
        }
        width: Theme.itemSizeSmall
        height: Theme.itemSizeExtraSmall * 0.8

        Rectangle {
            anchors.fill: parent
            color: "#808080"
            radius: Theme.paddingSmall
        }
        Rectangle {
            anchors.fill: parent
            color: row.shown
            radius: Theme.paddingSmall
            border.width: 1
            border.color: Theme.rgba(Theme.primaryColor, 0.4)
        }
    }

    onClicked: {
        var dialog = pageStack.push(Qt.resolvedUrl("ColorDialog.qml"), {
            title: row.label,
            value: String(row.shown),
            showAlpha: row.showAlpha
        })
        dialog.accepted.connect(function () {
            if (dialog.useDefault)
                AppState.reset([row.settingKey])
            else
                AppState.set(row.settingKey, dialog.pickedColor)
        })
    }
}
