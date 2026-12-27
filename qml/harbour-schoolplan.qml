import QtQuick 2.0
import Sailfish.Silica 1.0
import "pages"
import "components"

ApplicationWindow {
    id: app

    // AppState reads the stored account first, so a signed-in user lands on
    // the timetable straight away.
    initialPage: AppState.loggedIn ? timetablePage : loginPage

    cover: Qt.resolvedUrl("cover/CoverPage.qml")
    allowedOrientations: defaultAllowedOrientations
    _defaultPageOrientations: Orientation.All // pages are portrait only otherwise

    Component {
        id: timetablePage
        TimetablePage {}
    }
    Component {
        id: loginPage
        LoginPage {}
    }
}
