.pragma library

// Turns the raw WebUntis timetable data into display items.
// ES5 only (Qt 5.6): no let/const, arrow functions, Array.find, padStart.
//
// Dates are "yyyy-MM-dd" strings, times are minutes since midnight. WebUntis
// sends local school time with a literal "Z" ("2026-11-23T07:45Z"): that Z is
// NOT UTC, so the text is parsed as-is and never converted.

// ------------------------------------------------------------------ colours

// "#AARRGGBB" or "#RRGGBB" -> {r, g, b, a} with every channel 0..1
function parseColor(s) {
    var m = /^#?([0-9a-fA-F]{2})?([0-9a-fA-F]{6})$/.exec(s || "")
    if (!m)
        return {r: 0, g: 0, b: 0, a: 0}
    var rgb = m[2]
    return {
        r: parseInt(rgb.substring(0, 2), 16) / 255,
        g: parseInt(rgb.substring(2, 4), 16) / 255,
        b: parseInt(rgb.substring(4, 6), 16) / 255,
        a: m[1] ? parseInt(m[1], 16) / 255 : 1
    }
}

// Channels 0..1 -> {h, s, l}, each 0..1; h is 0 for greys.
// (The hsl... properties of a QML color need a newer Qt than Sailfish OS has.)
function toHsl(r, g, b) {
    var max = Math.max(r, g, b)
    var min = Math.min(r, g, b)
    var d = max - min
    var l = (max + min) / 2
    if (d === 0)
        return {h: 0, s: 0, l: l}
    var h = max === r ? (g - b) / d + (g < b ? 6 : 0)
          : max === g ? (b - r) / d + 2
                      : (r - g) / d + 4
    return {h: h / 6, s: d / (1 - Math.abs(2 * l - 1)), l: l}
}

function luminance(s) {
    var c = parseColor(s)
    return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
}

// -------------------------------------------------------------------- dates

function pad2(n) {
    return (n < 10 ? "0" : "") + n
}

function minutesToStr(m) {
    return pad2(Math.floor(m / 60)) + ":" + pad2(m % 60)
}

// Local date at noon (DST safe for day arithmetic)
function parseDate(s) {
    var p = s.split("-")
    return new Date(parseInt(p[0], 10), parseInt(p[1], 10) - 1, parseInt(p[2], 10), 12, 0, 0)
}

function fmtDate(d) {
    return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
}

function today() {
    return fmtDate(new Date())
}

function nowMinutes() {
    var d = new Date()
    return d.getHours() * 60 + d.getMinutes()
}

function addDays(s, n) {
    var d = parseDate(s)
    d.setDate(d.getDate() + n)
    return fmtDate(d)
}

// 0 = Monday ... 6 = Sunday
function dowOf(s) {
    return (parseDate(s).getDay() + 6) % 7
}

function mondayOf(s) {
    return addDays(s, -dowOf(s))
}

// ISO calendar week number
function weekNumber(s) {
    var d = parseDate(s)
    var day = (d.getDay() + 6) % 7
    d.setDate(d.getDate() - day + 3)                  // Thursday of this week
    var firstThursday = new Date(d.getFullYear(), 0, 4, 12, 0, 0)
    var fday = (firstThursday.getDay() + 6) % 7
    firstThursday.setDate(firstThursday.getDate() - fday + 3)
    return 1 + Math.round((d.getTime() - firstThursday.getTime()) / (7 * 24 * 3600 * 1000))
}

// "2026-11-23T07:45Z" -> {date, minutes}
function parseDateTime(s) {
    var m = /^(\d{4}-\d{2}-\d{2})T(\d{2}):(\d{2})/.exec(s || "")
    if (!m)
        return null
    return {date: m[1], minutes: parseInt(m[2], 10) * 60 + parseInt(m[3], 10)}
}

// "T07:45" -> minutes
function parseTime(s) {
    var m = /(\d{1,2}):(\d{2})/.exec(s || "")
    return m ? parseInt(m[1], 10) * 60 + parseInt(m[2], 10) : 0
}

// --------------------------------------------------------------- master data

function buildLookup(master) {
    var lookup = {SUBJECT: {}, TEACHER: {}, ROOM: {}, CLASS: {}}
    if (!master)
        return lookup
    var map = {SUBJECT: master.subjects, TEACHER: master.teachers, ROOM: master.rooms, CLASS: master.klassen}
    for (var type in map) {
        var list = map[type] || []
        for (var i = 0; i < list.length; ++i)
            lookup[type][list[i].id] = list[i]
    }
    return lookup
}

var DAY_INDEX = {MON: 0, TUE: 1, WED: 2, THU: 3, FRI: 4, SAT: 5, SUN: 6}

// -> {byDow: {0: [{label, start, end}], ...}, dows: [0, 1, 2, 3, 4]}
function buildTimeGrid(master) {
    var grid = {byDow: {}, dows: []}
    var days = (master && master.timeGrid && master.timeGrid.days) || []
    for (var i = 0; i < days.length; ++i) {
        var idx = DAY_INDEX[String(days[i].day).substring(0, 3).toUpperCase()]
        if (idx === undefined)
            continue
        var units = []
        for (var j = 0; j < (days[i].units || []).length; ++j) {
            var u = days[i].units[j]
            units.push({label: u.label, start: parseTime(u.startTime), end: parseTime(u.endTime)})
        }
        grid.byDow[idx] = units
        grid.dows.push(idx)
    }
    if (grid.dows.length === 0) {
        // No time grid from the server: hourly units 8-16, Monday to Friday
        var def = []
        for (var h = 8; h < 16; ++h)
            def.push({label: String(h - 7), start: h * 60, end: h * 60 + 50})
        for (var d = 0; d < 5; ++d) {
            grid.byDow[d] = def
            grid.dows.push(d)
        }
    }
    grid.dows.sort(function (a, b) { return a - b })
    return grid
}

// Merges master data from a timetable response into the stored one (like
// BetterUntis' upsert): the data from the sign-in does not necessarily
// contain every subject/teacher/room of the timetable, the timetable
// response carries the missing ones. Returns {master, changed}.
var MASTER_LISTS = ["subjects", "teachers", "rooms", "klassen", "departments", "holidays",
                    "absenceReasons", "duties", "eventReasons", "eventReasonGroups",
                    "excuseStatuses", "teachingMethods", "schoolyears"]

function mergeMaster(current, incoming) {
    var out = {}
    var changed = false
    var key
    for (key in (current || {}))
        out[key] = current[key]
    if (!incoming)
        return {master: out, changed: false}

    for (var i = 0; i < MASTER_LISTS.length; ++i) {
        key = MASTER_LISTS[i]
        var add = incoming[key]
        if (!add || add.length === 0)
            continue
        var list = (out[key] || []).slice()
        var index = {}
        for (var j = 0; j < list.length; ++j)
            index[list[j].id] = j
        for (var k = 0; k < add.length; ++k) {
            var pos = index[add[k].id]
            if (pos === undefined) {
                index[add[k].id] = list.length
                list.push(add[k])
                changed = true
            } else if (JSON.stringify(list[pos]) !== JSON.stringify(add[k])) {
                list[pos] = add[k]
                changed = true
            }
        }
        out[key] = list
    }
    if (incoming.timeGrid && incoming.timeGrid.days && incoming.timeGrid.days.length > 0
            && JSON.stringify(incoming.timeGrid) !== JSON.stringify(out.timeGrid)) {
        out.timeGrid = incoming.timeGrid
        changed = true
    }
    if (incoming.timeStamp && incoming.timeStamp !== out.timeStamp)
        out.timeStamp = incoming.timeStamp
    return {master: out, changed: changed}
}

// ---------------------------------------------------------- date navigation

function isSchoolDay(date, grid) {
    return grid.dows.indexOf(dowOf(date)) >= 0
}

function stepSchoolDay(date, dir, grid) {
    var d = addDays(date, dir)
    for (var guard = 0; guard < 7 && !isSchoolDay(d, grid); ++guard)
        d = addDays(d, dir)
    return d
}

// Where the view starts when it opens or when "today" is pressed.
function anchorFor(date, viewDays, grid) {
    var d = isSchoolDay(date, grid) ? date : stepSchoolDay(date, 1, grid)
    return viewDays === 0 ? mondayOf(d) : d
}

function shiftAnchor(anchor, dir, viewDays, grid) {
    if (viewDays === 0)
        return addDays(mondayOf(anchor), 7 * dir)
    var d = anchor
    for (var i = 0; i < viewDays; ++i)
        d = stepSchoolDay(d, dir, grid)
    return d
}

function visibleDates(anchor, viewDays, grid) {
    var out = []
    if (viewDays === 0) {
        var monday = mondayOf(anchor)
        for (var i = 0; i < grid.dows.length; ++i)
            out.push(addDays(monday, grid.dows[i]))
    } else {
        var d = isSchoolDay(anchor, grid) ? anchor : stepSchoolDay(anchor, 1, grid)
        for (var k = 0; k < viewDays; ++k) {
            out.push(d)
            d = stepSchoolDay(d, 1, grid)
        }
    }
    return out
}

// Mondays of all weeks that the given dates touch (one request per week)
function weeksOf(dates) {
    var out = []
    for (var i = 0; i < dates.length; ++i) {
        var m = mondayOf(dates[i])
        if (out.indexOf(m) < 0)
            out.push(m)
    }
    return out
}

// -------------------------------------------------------------- period items

function normalizeColor(c) {
    if (!c)
        return ""
    return /^[0-9a-fA-F]{6}$/.test(c) ? "#" + c : c
}

function elementInfo(lookup, type, el) {
    var obj = lookup[type][el.id]
    var org = el.orgId !== undefined ? lookup[type][el.orgId] : null
    function shortOf(o) {
        return o ? (o.name || o.longName || "") : ""
    }
    function longOf(o) {
        if (!o)
            return ""
        if (type === "TEACHER" && (o.firstName || o.lastName))
            return ((o.firstName || "") + " " + (o.lastName || "")).replace(/^\s+|\s+$/g, "")
        return o.longName || o.name || ""
    }
    var changed = el.orgId !== undefined && el.orgId !== 0 && el.orgId !== el.id
    return {
        id: el.id,
        // unknown subjects show "?", unknown teachers/rooms stay empty
        short: el.id === 0 ? "" : (shortOf(obj) || (type === "SUBJECT" ? "?" : "")),
        long: el.id === 0 ? "" : (longOf(obj) || shortOf(obj) || (type === "SUBJECT" ? "?" : "")),
        changed: changed,
        removed: el.id === 0 && el.orgId !== 0 && el.orgId !== undefined,
        orgShort: changed ? (shortOf(org) || "?") : "",
        orgLong: changed ? (longOf(org) || shortOf(org) || "?") : "",
        backColor: obj ? normalizeColor(obj.backColor) : "",
        foreColor: obj ? normalizeColor(obj.foreColor) : ""
    }
}

function joinShort(list) {
    var parts = []
    for (var i = 0; i < list.length; ++i)
        if (list[i].short)
            parts.push(list[i].short)
    return parts.join(", ")
}

function hasState(period, name) {
    var is = period["is"] || []
    return is.indexOf(name) >= 0
}

function convertPeriod(p, lookup) {
    var start = parseDateTime(p.startDateTime)
    var end = parseDateTime(p.endDateTime)
    if (!start || !end)
        return null

    var groups = {SUBJECT: [], TEACHER: [], ROOM: [], CLASS: []}
    var sig = []
    var elements = p.elements || []
    for (var i = 0; i < elements.length; ++i) {
        var el = elements[i]
        sig.push(el.type + ":" + el.id + ":" + el.orgId)
        if (groups[el.type])
            groups[el.type].push(elementInfo(lookup, el.type, el))
    }
    sig.sort()

    var changed = false
    for (var type in groups)
        for (var k = 0; k < groups[type].length; ++k)
            if (groups[type][k].changed || groups[type][k].removed)
                changed = true

    var subject = groups.SUBJECT.length > 0 ? groups.SUBJECT[0] : null
    var text = p.text || {}
    var exam = p.exam ? {name: p.exam.name || "", text: p.exam.text || "", type: p.exam.examtype || ""} : null

    var homeWorks = []
    var hw = p.homeWorks || []
    for (var h = 0; h < hw.length; ++h)
        homeWorks.push({text: hw[h].text || "", remark: hw[h].remark || "", due: hw[h].endDate || "", completed: !!hw[h].completed})

    var states = p["is"] || []
    return {
        id: p.id,
        lessonId: p.lessonId,
        date: start.date,
        dow: dowOf(start.date),
        start: start.minutes,
        end: end.minutes,
        title: subject ? subject.short : (text.lesson ? text.lesson.substring(0, 12) : ""),
        subjects: groups.SUBJECT,
        teachers: groups.TEACHER,
        rooms: groups.ROOM,
        classes: groups.CLASS,
        states: states,
        isCancelled: states.indexOf("CANCELLED") >= 0,
        isExam: states.indexOf("EXAM") >= 0 || !!p.exam,
        isIrregularState: states.indexOf("IRREGULAR") >= 0,
        hasChange: changed,
        // The school's own colours: subject colour first, lesson colour second
        schoolBack: (subject && subject.backColor) || normalizeColor(p.backColor),
        schoolFore: (subject && subject.foreColor) || normalizeColor(p.foreColor),
        textLesson: text.lesson || "",
        textSubstitution: text.substitution || "",
        textInfo: text.info || "",
        exam: exam,
        homeWorks: homeWorks,
        onlineLink: p.onlinePeriodLink || "",
        signature: [p.lessonId, states.join(","), sig.join(","), text.lesson, text.substitution, text.info,
                    p.backColor, p.foreColor, p.exam ? p.exam.id : ""].join("|")
    }
}

// Joins directly consecutive identical lessons of one day (double lessons).
function mergeConsecutive(items, grid) {
    items.sort(function (a, b) {
        return a.date < b.date ? -1 : a.date > b.date ? 1 : a.start - b.start || a.end - b.end
    })
    var out = []
    var used = {}
    for (var i = 0; i < items.length; ++i) {
        if (used[i])
            continue
        var cur = items[i]
        var units = grid.byDow[cur.dow] || []
        var grew = true
        while (grew) {
            grew = false
            var endIdx = -1
            for (var u = 0; u < units.length; ++u)
                if (units[u].end === cur.end)
                    endIdx = u
            if (endIdx < 0 || endIdx + 1 >= units.length)
                break
            var nextStart = units[endIdx + 1].start
            for (var j = i + 1; j < items.length; ++j) {
                if (used[j])
                    continue
                var cand = items[j]
                if (cand.date === cur.date && cand.start === nextStart && cand.signature === cur.signature) {
                    cur.end = cand.end
                    used[j] = true
                    grew = true
                    break
                }
            }
        }
        out.push(cur)
    }
    return out
}

// Side by side placement of lessons that overlap in time.
function layoutOverlaps(items) {
    var byDate = {}
    for (var i = 0; i < items.length; ++i) {
        if (!byDate[items[i].date])
            byDate[items[i].date] = []
        byDate[items[i].date].push(items[i])
    }
    for (var date in byDate) {
        var list = byDate[date]
        list.sort(function (a, b) { return a.start - b.start || b.end - a.end })
        var cluster = []
        var colEnds = []
        var clusterEnd = -1
        var flush = function () {
            var total = colEnds.length
            for (var c = 0; c < cluster.length; ++c) {
                var it = cluster[c]
                it.cols = total
                // span: use the free columns to the right while nothing else
                // is in them at the same time
                it.span = 1
                for (var right = it.col + 1; right < total; ++right) {
                    var blocked = false
                    for (var o = 0; o < cluster.length; ++o) {
                        var other = cluster[o]
                        if (other.col === right && other.start < it.end && it.start < other.end) {
                            blocked = true
                            break
                        }
                    }
                    if (blocked)
                        break
                    ++it.span
                }
            }
            cluster = []
            colEnds = []
            clusterEnd = -1
        }
        for (var n = 0; n < list.length; ++n) {
            var it = list[n]
            if (cluster.length > 0 && it.start >= clusterEnd)
                flush()
            // free column with the longest run of free columns after it, so that
            // the lesson can later widen into them (first one on a tie)
            var col = -1
            var bestRun = 0
            for (var k = 0; k < colEnds.length; ++k) {
                if (colEnds[k] > it.start)
                    continue
                var run = 1
                while (k + run < colEnds.length && colEnds[k + run] <= it.start)
                    ++run
                if (run > bestRun) {
                    bestRun = run
                    col = k
                }
            }
            if (col < 0) {
                col = colEnds.length
                colEnds.push(0)
            }
            colEnds[col] = it.end
            it.col = col
            cluster.push(it)
            clusterEnd = Math.max(clusterEnd, it.end)
        }
        flush()
    }
}

// Personal timetable: drops lessons whose subjects are all in the hidden list
// (class accounts list the lessons of every group).
function filterHidden(rawPeriods, hiddenIds) {
    if (!hiddenIds || hiddenIds.length === 0)
        return rawPeriods
    var hidden = {}
    for (var i = 0; i < hiddenIds.length; ++i)
        hidden[hiddenIds[i]] = true
    var out = []
    for (var k = 0; k < rawPeriods.length; ++k) {
        var els = rawPeriods[k].elements || []
        var subjects = 0
        var shown = 0
        for (var j = 0; j < els.length; ++j) {
            if (els[j].type !== "SUBJECT" || els[j].id === 0)
                continue
            ++subjects
            if (!hidden[els[j].id])
                ++shown
        }
        if (subjects === 0 || shown > 0)
            out.push(rawPeriods[k])
    }
    return out
}

// Many lessons at the same time (14 clubs after school, for example) cannot
// be drawn side by side. Where at least `threshold` lessons overlap, the
// lessons that lie completely inside that stretch are replaced by one group
// block that lists them. Lessons reaching out of it stay as they are.
function groupDense(items, threshold) {
    if (!threshold || threshold < 2)
        return items
    var byDate = {}
    var order = []
    for (var i = 0; i < items.length; ++i) {
        var d = items[i].date
        if (!byDate[d]) {
            byDate[d] = []
            order.push(d)
        }
        byDate[d].push(items[i])
    }
    var out = []
    var grouped = false
    for (var n = 0; n < order.length; ++n) {
        var list = byDate[order[n]]
        var pts = []
        for (var a = 0; a < list.length; ++a) {
            pts.push({t: list[a].start, d: 1})
            pts.push({t: list[a].end, d: -1})
        }
        pts.sort(function (x, y) { return x.t - y.t || x.d - y.d })     // ends before starts
        var intervals = []
        var count = 0
        var open = -1
        for (var q = 0; q < pts.length; ++q) {
            count += pts[q].d
            if (count >= threshold && open < 0) {
                open = pts[q].t
            } else if (count < threshold && open >= 0) {
                if (intervals.length > 0 && intervals[intervals.length - 1][1] === open)
                    intervals[intervals.length - 1][1] = pts[q].t       // touching: one stretch
                else
                    intervals.push([open, pts[q].t])
                open = -1
            }
        }
        var used = {}
        var groups = []
        for (var v = 0; v < intervals.length; ++v) {
            var lo = intervals[v][0]
            var hi = intervals[v][1]
            var members = []
            for (var m = 0; m < list.length; ++m)
                if (!used[m] && list[m].start >= lo && list[m].end <= hi)
                    members.push(m)
            if (members.length < 2)
                continue
            var group = {
                isGroup: true, id: "g:" + order[n] + ":" + lo, lessonId: 0,
                date: order[n], dow: list[members[0]].dow, start: 24 * 60, end: 0, title: "",
                subjects: [], teachers: [], rooms: [], classes: [], states: [],
                isCancelled: false, isExam: false, isIrregularState: false, hasChange: false,
                schoolBack: "", schoolFore: "", textLesson: "", textSubstitution: "", textInfo: "",
                exam: null, homeWorks: [], onlineLink: "", signature: "group", members: []
            }
            var names = []
            for (var w = 0; w < members.length; ++w) {
                var it = list[members[w]]
                used[members[w]] = true
                group.members.push(it)
                group.start = Math.min(group.start, it.start)
                group.end = Math.max(group.end, it.end)
                if (it.title && names.indexOf(it.title) < 0)
                    names.push(it.title)
            }
            group.members.sort(function (x, y) { return x.start - y.start || (x.title < y.title ? -1 : 1) })
            group.summary = names.slice(0, 4).join(", ") + (names.length > 4 ? ", …" : "")
            groups.push(group)
            grouped = true
        }
        for (var r = 0; r < list.length; ++r)
            if (!used[r])
                out.push(list[r])
        out = out.concat(groups)
    }
    if (grouped)
        layoutOverlaps(out)
    return out
}

// opts: {hideCancelled, merge}
function processPeriods(rawPeriods, lookup, grid, opts) {
    var items = []
    for (var i = 0; i < rawPeriods.length; ++i) {
        var it = convertPeriod(rawPeriods[i], lookup)
        if (!it)
            continue
        if (opts.hideCancelled && it.isCancelled)
            continue
        items.push(it)
    }
    if (opts.merge)
        items = mergeConsecutive(items, grid)
    else
        items.sort(function (a, b) { return a.date < b.date ? -1 : a.date > b.date ? 1 : a.start - b.start })
    layoutOverlaps(items)
    return items
}

// The unit list with the most units: the hour numbers of the range setting
// refer to it (as in BetterUntis).
function longestUnits(grid) {
    var best = []
    for (var i = 0; i < grid.dows.length; ++i) {
        var units = grid.byDow[grid.dows[i]] || []
        if (units.length > best.length)
            best = units
    }
    return best
}

// The "hour range" setting: first and last lesson number to show (1-based,
// last = 0 means up to the end). Returns null when everything is shown,
// otherwise {first, last, start, end} with start/end in minutes.
function hourWindow(grid, first, last) {
    var units = longestUnits(grid)
    var n = units.length
    if (n === 0)
        return null
    var f = Math.max(1, Math.min(first || 1, n))
    var l = last > 0 ? Math.min(last, n) : n
    if (l < f)
        l = f
    if (f <= 1 && l >= n)
        return null
    return {first: f, last: l, start: units[f - 1].start, end: units[l - 1].end}
}

// Lessons completely outside the shown hours are not displayed.
function clipToWindow(items, win) {
    if (!win)
        return items
    var out = []
    for (var i = 0; i < items.length; ++i)
        if (items[i].end > win.start && items[i].start < win.end)
            out.push(items[i])
    return out
}

// Hour range of the visible days: grid units, widened for lessons outside it
// (unless a hour window is set, which fixes it)
function timeRange(grid, dates, items, win) {
    if (win)
        return {start: win.start, end: win.end}
    var lo = 24 * 60
    var hi = 0
    for (var i = 0; i < dates.length; ++i) {
        var units = grid.byDow[dowOf(dates[i])] || []
        for (var u = 0; u < units.length; ++u) {
            lo = Math.min(lo, units[u].start)
            hi = Math.max(hi, units[u].end)
        }
    }
    for (var k = 0; k < items.length; ++k) {
        if (dates.indexOf(items[k].date) < 0)
            continue
        lo = Math.min(lo, items[k].start)
        hi = Math.max(hi, items[k].end)
    }
    if (hi <= lo) {
        lo = 8 * 60
        hi = 16 * 60
    }
    return {start: lo, end: hi}
}

// Units for the time axis: the visible day with the most units, limited to
// the hour window; renumber from 1 when resetNumbers is set.
function axisUnits(grid, dates, win, resetNumbers) {
    var units = []
    for (var i = 0; i < dates.length; ++i) {
        var u = grid.byDow[dowOf(dates[i])]
        if (u && u.length > units.length)
            units = u
    }
    if (!win)
        return units
    var out = []
    for (var k = win.first - 1; k < win.last && k < units.length; ++k) {
        out.push({
            label: resetNumbers ? String(k - win.first + 2) : units[k].label,
            start: units[k].start,
            end: units[k].end
        })
    }
    return out
}

// The lesson that is running now or starts next today (for the cover).
function nextItem(items, todayStr, nowMin) {
    var best = null
    for (var i = 0; i < items.length; ++i) {
        var it = items[i]
        if (it.date !== todayStr || it.isCancelled || it.end <= nowMin)
            continue
        if (!best || it.start < best.start)
            best = it
    }
    return best
}
