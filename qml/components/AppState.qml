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
        Untis.keyProvider = function (p) {
            return p.secretInStore && secretsAvailable() ? secretStore.load(secretName) : ""
        }
        Untis.after = function (ms, fn) {
            return delayComponent.createObject(state, { interval: ms, action: fn })
        }
        load()
    }

    // Runs `action` once after `interval`; used for request timeouts.
    property Component delayComponent: Component {
        Timer {
            property var action: null
            running: true
            onTriggered: { var a = action; destroy(); a() }
        }
    }

    // The access key lives in Sailfish Secrets (encrypted, bound to the device
    // lock), not in the SQLite file. The saved profile only says that it is
    // there ("secretInStore"); the key itself is kept in memory.
    readonly property string secretName: "access-key"

    function secretsAvailable() {
        return typeof secretStore !== "undefined"
    }

    function saveProfile(p) {
        var copy = {}
        for (var k in p)
            copy[k] = p[k]
        if (copy.secretInStore)
            copy.secret = ""
        Db.setJson("profile", copy)
    }

    // Puts the key into Sailfish Secrets. Returns "" or what went wrong; a new
    // sign-in is then not saved (never in plain text).
    function protectSecret(p) {
        if (p.anonymous || !p.secret || p.secretInStore)
            return ""
        if (secretsAvailable() && secretStore.store(secretName, p.secret)) {
            p.secretInStore = true
            console.log("access key: stored in Sailfish Secrets")
            return ""
        }
        return (secretsAvailable() ? secretStore.lastError() : "no secrets service") || "?"
    }

    function load() {
        values = Db.loadSettings()
        var p = Db.getJson("profile", null)
        if (p) {
            if (p.secretInStore) {
                p.secret = secretsAvailable() ? secretStore.load(secretName) : ""
                // Not readable: perhaps only for the moment. The account stays,
                // the saved timetable is shown, and every request tries to read
                // the key again (Untis.keyProvider).
                console.log("access key: " + (p.secret === "" ? "NOT READABLE in Sailfish Secrets" : "loaded from Sailfish Secrets"))
            } else if (p.secret && !p.anonymous) {
                // Saved by an older version: move the key into Sailfish Secrets
                protectSecret(p)
                if (p.secretInStore)
                    saveProfile(p)
            }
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

    // Returns "" or why the account could not be saved
    function signIn(result) {
        var p = result.profile
        var problem = protectSecret(p)
        if (problem)
            return problem
        saveProfile(p)
        Db.setJson("master", result.masterData)
        Db.removeLike("tt:%")
        applyMaster(result.masterData)
        profile = p
        updateCover()
        return ""
    }

    function signOut() {
        if (secretsAvailable())
            secretStore.remove(secretName)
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
        saveProfile(p)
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
        if (item.isGroup)
            return {back: Theme.rgba(Theme.highlightBackgroundColor, 0.35), fore: Theme.primaryColor,
                    strike: false, kind: "Group"}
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

    // ------------------------------------------- personal timetable (subjects)

    function hiddenSubjectIds() {
        return get("hiddenSubjects") || []
    }

    function isSubjectHidden(id) {
        return hiddenSubjectIds().indexOf(id) >= 0
    }

    function setSubjectHidden(id, hidden) {
        var list = hiddenSubjectIds().slice()
        var i = list.indexOf(id)
        if (hidden && i < 0)
            list.push(id)
        else if (!hidden && i >= 0)
            list.splice(i, 1)
        set("hiddenSubjects", list)
    }

    function setHiddenSubjects(ids) {
        set("hiddenSubjects", ids)
    }

    // Subjects that occur in the saved weeks: [{id, name, longName}], by name.
    // Hidden subjects stay in the list so that they can be shown again.
    function knownSubjects() {
        var seen = {}
        var keys = Db.keysLike("tt:" + profileKey() + ":%")
        for (var k = 0; k < keys.length; ++k) {
            var raw = Db.getJson(keys[k], [])
            for (var i = 0; i < raw.length; ++i) {
                var els = raw[i].elements || []
                for (var j = 0; j < els.length; ++j)
                    if (els[j].type === "SUBJECT" && els[j].id !== 0)
                        seen[els[j].id] = true
            }
        }
        var hidden = hiddenSubjectIds()
        for (var h = 0; h < hidden.length; ++h)
            seen[hidden[h]] = true
        var out = []
        for (var id in seen) {
            var sub = lookup.SUBJECT[id]
            out.push({id: parseInt(id, 10), name: sub ? (sub.name || sub.longName || "?") : "?",
                      longName: sub ? (sub.longName || "") : ""})
        }
        out.sort(function (a, b) { return a.name < b.name ? -1 : a.name > b.name ? 1 : 0 })
        return out
    }

    // ------------------------------------------------------------ helpers

    function profileKey() {
        return profile ? (profile.school + "/" + profile.user + "/" + profile.elemId) : ""
    }

    function cacheKey(monday) {
        return "tt:" + profileKey() + ":" + monday
    }

    function itemsOf(rawPeriods) {
        return TT.processPeriods(TT.filterHidden(rawPeriods, hiddenSubjectIds()), lookup, timeGrid, {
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
        if (err.code === "nokey")
            return qsTr("The access key could not be read from Sailfish Secrets (%1). Reload to try again; if that does not help, sign out in the settings and sign in again.")
                    .arg((secretsAvailable() ? secretStore.lastError() : "") || "?")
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
