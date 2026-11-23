import QtQuick 2.0
import Sailfish.Silica 1.0
import "../js/Timetable.js" as TT

// Free colour picker (hue / saturation / lightness / optional opacity).
// In:  value  - "#RRGGBB" or "#AARRGGBB"
// Out: pickedColor - "#AARRGGBB"; useDefault - the user asked for the default colour
Dialog {
    id: dialog

    property string title
    property string value: "#ff3b82c4"
    property bool showAlpha: true
    property bool allowDefault: true
    property bool useDefault: false
    readonly property string pickedColor: toArgb(current)

    property real hue: hueSlider.value
    property real sat: satSlider.value
    property real light: lightSlider.value
    property real alpha: showAlpha ? alphaSlider.value : 1.0
    readonly property color current: Qt.hsla(hue, sat, light, alpha)

    canAccept: true

    function hex2(v) {
        var s = Math.round(v * 255).toString(16)
        return s.length < 2 ? "0" + s : s
    }

    function toArgb(c) {
        return "#" + hex2(c.a) + hex2(c.r) + hex2(c.g) + hex2(c.b)
    }

    function rgbHex(c) {
        return "#" + hex2(c.r) + hex2(c.g) + hex2(c.b)
    }

    function setFrom(argb) {
        var p = TT.parseColor(argb)
        var c = Qt.rgba(p.r, p.g, p.b, p.a)
        hueSlider.value = c.hslHue < 0 ? 0 : c.hslHue
        satSlider.value = c.hslSaturation
        lightSlider.value = c.hslLightness
        alphaSlider.value = p.a
    }

    Component.onCompleted: setFrom(value)

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height

        Column {
            id: column
            width: parent.width

            DialogHeader {
                title: dialog.title
                acceptText: qsTr("Select")
            }

            Item {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                height: Theme.itemSizeLarge

                Rectangle {
                    // neutral backdrop so that transparency is visible
                    anchors.fill: parent
                    color: "#808080"
                    radius: Theme.paddingSmall
                }
                Rectangle {
                    anchors.fill: parent
                    color: dialog.current
                    radius: Theme.paddingSmall
                    border.width: 1
                    border.color: Theme.rgba(Theme.primaryColor, 0.4)
                }
            }

            Slider {
                id: hueSlider
                width: parent.width
                minimumValue: 0
                maximumValue: 1
                stepSize: 0.005
                label: qsTr("Hue")
                valueText: Math.round(value * 360) + "°"
            }
            Slider {
                id: satSlider
                width: parent.width
                minimumValue: 0
                maximumValue: 1
                stepSize: 0.01
                label: qsTr("Saturation")
                valueText: Math.round(value * 100) + "%"
            }
            Slider {
                id: lightSlider
                width: parent.width
                minimumValue: 0
                maximumValue: 1
                stepSize: 0.01
                label: qsTr("Lightness")
                valueText: Math.round(value * 100) + "%"
            }
            Slider {
                id: alphaSlider
                width: parent.width
                visible: dialog.showAlpha
                minimumValue: 0
                maximumValue: 1
                stepSize: 0.01
                label: qsTr("Opacity")
                valueText: Math.round(value * 100) + "%"
            }

            TextField {
                id: hexField
                width: parent.width
                label: qsTr("Colour code")
                placeholderText: "#RRGGBB"
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhPreferLowercase
                text: dialog.rgbHex(dialog.current)
                EnterKey.iconSource: "image://theme/icon-m-enter-close"
                EnterKey.onClicked: focus = false
                onTextChanged: {
                    if (!activeFocus)
                        return
                    if (/^#[0-9a-fA-F]{6}$/.test(text)) {
                        var p = TT.parseColor(text)
                        var c = Qt.rgba(p.r, p.g, p.b, 1)
                        hueSlider.value = c.hslHue < 0 ? 0 : c.hslHue
                        satSlider.value = c.hslSaturation
                        lightSlider.value = c.hslLightness
                    }
                }
            }
            // keep the field in step with the sliders while it is not being edited
            Connections {
                target: dialog
                onCurrentChanged: if (!hexField.activeFocus) hexField.text = dialog.rgbHex(dialog.current)
            }

            Button {
                visible: dialog.allowDefault
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Use default colour")
                onClicked: {
                    dialog.useDefault = true
                    dialog.accept()
                }
            }
        }

        VerticalScrollDecorator {}
    }
}
