.pragma library

// Default values of all user settings. A value stored by the user overrides
// the default; reset = delete the stored value. Colours are "#AARRGGBB"
// strings (Qt format); "" means "use the theme colour".
//
// Qt 5.6 JavaScript is ES5 only: no let/const, arrow functions, templates.

var defaults = {
    // --- timetable ---
    viewDays: 0,                    // 0 = whole school week, 1..4 = that many days
    hideCancelled: false,
    substitutionsIrregular: true,   // lessons with a changed teacher/room/subject count as irregular
    mergeLessons: true,             // join consecutive identical lessons (double lessons)
    hideTimestamps: false,
    hourScale: 1.0,                 // vertical zoom
    groupOverlaps: true,            // show many parallel lessons as one group block
    groupThreshold: 5,              // ... from this many lessons at the same time
    hiddenSubjects: [],             // personal timetable: ids of subjects that are not shown
    hourFirst: 1,                   // first lesson number to show
    hourLast: 0,                    // last lesson number to show, 0 = up to the end
    resetHourNumbers: false,        // number the shown hours from 1
    boldName: true,
    centerInfo: false,
    nameFontScale: 1.0,
    infoFontScale: 1.0,
    cornerRadius: 6,

    // --- colours ---
    schoolColorRegular: true,       // use the colours the school's server sends, per lesson state
    schoolColorExam: true,          // (switch off to use the own colours below instead)
    schoolColorIrregular: true,
    schoolColorCancelled: true,
    colorRegular: "#ff3b82c4",
    colorExam: "#ffd64545",
    colorIrregular: "#ffe08a1e",
    colorCancelled: "#ff8c8c8c",
    colorPastDay: "#33808080",
    colorFutureDay: "#00000000",
    colorMarker: ""                 // "" = theme highlight colour
}

// Settings that belong to the "Colours" group (used by "reset colours").
var colorKeys = [
    "schoolColorRegular", "schoolColorExam", "schoolColorIrregular", "schoolColorCancelled",
    "colorRegular", "colorExam", "colorIrregular", "colorCancelled",
    "colorPastDay", "colorFutureDay", "colorMarker"
]
