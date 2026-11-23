import QtQuick 2.0
import Sailfish.Silica 1.0
import "."

// A switch bound to a boolean user setting.
TextSwitch {
    property string key

    width: parent ? parent.width : implicitWidth
    checked: AppState.get(key)
    onClicked: AppState.set(key, checked)
}
