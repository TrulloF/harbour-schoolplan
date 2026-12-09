pragma Singleton
import QtQuick 2.0
import Sailfish.Silica 1.0
import "../js/Db.js" as Db
import "../js/Config.js" as Config
import "../js/Untis.js" as Untis
import "../js/Timetable.js" as TT

// Everything that is shared between pages and the cover: the signed-in
// profile, the school's master data, user settings, colour rules.
QtObject {
    id: state

    // --- account ---
    property var profile: null          // see Untis.finishProfile()
    property var lookup: ({SUBJECT: {}, TEACHER: {}, ROOM: {}, CLASS: {}})
    property var timeGrid: TT.buildTimeGrid(null)
    readonly property bool loggedIn: profile !== null

    // --- user settings (only values that differ from Config.defaults) ---
    property var values: ({})

    // --- cover ---
    property string coverTitle: ""
    property string coverDetail: ""

    Component.onCompleted: {
        // `totp` is the C++ helper from the root context. Set here because
        // AppState is created before the first page can make a request.
        Untis.otpProvider = function (secret, timeMs) {
            return totp.code(secret, timeMs)
        }
        load()
    }

    function load() {
        values = Db.loadSettings()
        var p = Db.getJson("profile", null)
        if (p) {
            var master = Db.getJson("master", null)
            applyMaster(master)
            profile = p
            updateCover()
        }
    }

    function applyMaster(master) {
        lookup = TT.buildLookup(master)
        timeGrid = TT.buildTimeGrid(master)
    }

    function signIn(result) {
        Db.setJson("profile", result.profile)
        Db.setJson("master", result.masterData)
        Db.removeLike("tt:%")
        applyMaster(result.masterData)
        profile = result.profile
        updateCover()
    }

    function signOut() {
        Db.remove("profile")
        Db.remove("master")
        Db.removeLike("tt:%")
        profile = null
        lookup = TT.buildLookup(null)
        timeGrid = TT.buildTimeGrid(null)
        coverTitle = ""
        coverDetail = ""
    }

    // Every timetable response may carry master data the sign-in did not
    // contain (names and colours of subjects, teachers, rooms): merge it.
    function updateMaster(incoming) {
        if (!incoming || !profile)
            return
        var merged = TT.mergeMaster(Db.getJson("master", null), incoming)
        if (!merged.changed)
            return
        Db.setJson("master", merged.master)
        applyMaster(merged.master)
        var p = profile
        p.masterDataTimestamp = merged.master.timeStamp || p.masterDataTimestamp
        Db.setJson("profile", p)
        profile = p
    }

    // True while no subject names are known yet
    function masterIsEmpty() {
        for (var id in lookup.SUBJECT)
            return false
        return true
    }

    // ---------------------------------------------------------- settings

    function get(key) {
        var v = values[key]
        return v !== undefined ? v : Config.defaults[key]
    }

    function set(key, value) {
        var o = {}
        for (var k in values)
            o[k] = values[k]
        o[key] = value
        values = o
        Db.saveSetting(key, value)
    }

    function reset(keys) {
        var o = {}
        for (var k in values)
            if (keys.indexOf(k) < 0)
                o[k] = values[k]
        values = o
        for (var i = 0; i < keys.length; ++i)
            Db.deleteSetting(keys[i])
    }

    // Number of lessons per day in the time grid (upper limit of the hour range)
    readonly property int maxHours: TT.longestUnits(timeGrid).length

    function effectiveHourLast() {
        var l = get("hourLast")
        return (l > 0 && l < maxHours) ? l : maxHours
    }

    function setHourFirst(v) {
        set("hourFirst", v)
        if (effectiveHourLast() < v)
            set("hourLast", v >= maxHours ? 0 : v)
    }

    function setHourLast(v) {
        set("hourLast", v >= maxHours ? 0 : v)
        if (get("hourFirst") > v)
            set("hourFirst", v)
    }

    function isDefault(key) {
        return values[key] === undefined
    }

    function resetColors() {
        reset(Config.colorKeys)
    }

    // ------------------------------------------------------------ colours

    function markerColor() {
        var c = get("colorMarker")
        return c === "" ? Theme.highlightColor : c
    }

    // Colours of a lesson box: {back, fore, strike}
    function lessonColors(item) {
        var kind
        if (item.isExam)
            kind = "Exam"
        else if (item.isCancelled)
            kind = "Cancelled"
        else if (item.isIrregularState || (get("substitutionsIrregular") && item.hasChange))
            kind = "Irregular"
        else
            kind = "Regular"

        var back
        var fore = ""
        if (get("schoolColor" + kind) && item.schoolBack) {
            back = item.schoolBack
            // The server often sends white text for every background, which is
            // unreadable on light colours: keep its text colour only if it contrasts.
            if (item.schoolFore && Math.abs(TT.luminance(back) - TT.luminance(item.schoolFore)) > 0.4)
                fore = item.schoolFore
        } else {
            back = get("color" + kind)
        }
        if (fore === "") {
            // readable text on the chosen background; weak alpha shows the page behind it
            fore = TT.parseColor(back).a < 0.55 ? Theme.primaryColor
                                                : (TT.luminance(back) > 0.6 ? "#1b1b1b" : "#ffffff")
        }
        return {back: back, fore: fore, strike: item.isCancelled, kind: kind}
    }

    // ------------------------------------------------------------ helpers

    function profileKey() {
        return profile ? (profile.school + "/" + profile.user + "/" + profile.elemId) : ""
    }

    function cacheKey(monday) {
        return "tt:" + profileKey() + ":" + monday
    }

    function itemsOf(rawPeriods) {
        return TT.processPeriods(rawPeriods, lookup, timeGrid, {
            hideCancelled: get("hideCancelled"),
            merge: get("mergeLessons")
        })
    }

    // Next lesson from the cached current week (no network on the cover)
    function updateCover() {
        if (!profile) {
            coverTitle = ""
            coverDetail = ""
            return
        }
        var day = TT.today()
        var raw = Db.getJson(cacheKey(TT.mondayOf(day)), null)
        if (!raw) {
            coverTitle = qsTr("School Plan")
            coverDetail = ""
            return
        }
        var it = TT.nextItem(itemsOf(raw), day, TT.nowMinutes())
        if (!it) {
            coverTitle = qsTr("No more lessons")
            coverDetail = qsTr("today")
            return
        }
        var running = TT.nowMinutes() >= it.start
        coverTitle = (it.title || "?") + (it.rooms.length > 0 ? "  " + TT.joinShort(it.rooms) : "")
        coverDetail = (running ? qsTr("until %1").arg(TT.minutesToStr(it.end))
                               : qsTr("at %1").arg(TT.minutesToStr(it.start)))
    }

    // Translated, human readable text for an API error
    function errorText(err) {
        if (!err)
            return ""
        switch (err.code) {
        case "network":
            return qsTr("No connection to the server.")
        case "parse":
            return qsTr("Unexpected answer from the server (%1).").arg(err.message)
        case Untis.ERR_TOO_MANY_RESULTS:
            return qsTr("Too many results - please be more specific.")
        case Untis.ERR_INVALID_SCHOOL:
            return qsTr("This school was not found.")
        case Untis.ERR_INVALID_PASSWORD:
            return qsTr("Wrong user name or password.")
        case Untis.ERR_SECOND_FACTOR:
            return qsTr("A second factor (token) is required.")
        case Untis.ERR_AUTH_REQUIRED:
        case Untis.ERR_AUTH_ERROR:
            return qsTr("Sign-in failed. Please sign in again.")
        case Untis.ERR_INVALID_CLIENT_TIME:
            return qsTr("The clock of this device is wrong. Please correct date and time.")
        case Untis.ERR_NO_RIGHT:
        case Untis.ERR_NO_PUBLIC_ACCESS:
            return qsTr("Your account is not allowed to see this.")
        case Untis.ERR_METHOD_NOT_FOUND:
            return qsTr("Your school's server does not offer this.")
        default:
            return err.message !== "" ? err.message : qsTr("Error %1").arg(err.code)
        }
    }
}
