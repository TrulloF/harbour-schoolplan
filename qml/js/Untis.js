.pragma library

// WebUntis mobile JSON-RPC client (the interface the official Untis Mobile app
// and BetterUntis use: jsonrpc_intern.do).
//
// Authentication, no QR code needed:
//   1. getAppSharedSecret(userName, password)  ->  the app secret (base32)
//   2. every later request carries  auth = {user, otp, clientTime}
//      where otp = TOTP(secret, clientTime). The secret is stored, the
//      password is not.
// If step 1 fails (e.g. Microsoft 365 / SSO schools), the "password" is tried
// as the secret itself: that is the key from the QR code.
//
// All calls are asynchronous: callback(err, result). err is null on success,
// otherwise {code, message}. Codes: Untis error numbers, or the strings
// "network" and "parse".

var SCHOOLSEARCH_URL = "https://schoolsearch.webuntis.com/schoolquery2"
var DEMO_BASE = "https://api.sapuseven.com/untis/testing"

// Set from QML (Totp lives in the C++ context): function (secret, timeMs) -> int
var otpProvider = function (secret, timeMs) {
    return 0
}

// Set from QML: reads the access key again if it could not be read before;
// returns "" if it still cannot.
var keyProvider = function (profile) {
    return ""
}

// Set from QML: function (ms, fn) -> timer object. QML's XMLHttpRequest knows
// no timeout, so a server that never answers would keep the app waiting.
var after = null
var TIMEOUT = 30000

var ERR_TOO_MANY_RESULTS = -6003
var ERR_METHOD_NOT_FOUND = -32601
var ERR_INVALID_SCHOOL = -8500
var ERR_INVALID_PASSWORD = -8504
var ERR_NO_RIGHT = -8509
var ERR_SECOND_FACTOR = -8519
var ERR_AUTH_REQUIRED = -8520
var ERR_AUTH_ERROR = -8521
var ERR_NO_PUBLIC_ACCESS = -8523
var ERR_INVALID_CLIENT_TIME = -8524

function pad(n) {
    return (n < 10 ? "0" : "") + n
}

function fmtDate(d) {
    return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate())
}

// ---------------------------------------------------------------- transport

function rpc(url, method, params, callback) {
    if (params.auth && params.auth.otp === null) {
        callback({code: "nokey", message: ""})
        return
    }
    var finished = false
    var timer = null
    var xhr = new XMLHttpRequest()
    xhr.onreadystatechange = function () {
        if (xhr.readyState !== XMLHttpRequest.DONE || finished)
            return
        finished = true
        if (timer)
            timer.destroy()

        if (xhr.status === 0) {
            callback({code: "network", message: ""})
            return
        }
        var data
        try {
            data = JSON.parse(xhr.responseText)
        } catch (e) {
            callback({code: "parse", message: "HTTP " + xhr.status})
            return
        }
        if (data && data.error) {
            callback({code: data.error.code, message: data.error.message || ""})
        } else if (data && data.result !== undefined) {
            callback(null, data.result)
        } else {
            callback({code: "parse", message: "HTTP " + xhr.status})
        }
    }
    if (after)
        timer = after(TIMEOUT, function () {
            if (finished)
                return
            finished = true
            xhr.abort()
            callback({code: "network", message: ""})
        })
    xhr.open("POST", url)
    xhr.setRequestHeader("Content-Type", "application/json")
    xhr.send(JSON.stringify({
        id: "untis-mobile-android",
        jsonrpc: "2.0",
        method: method,
        params: [params]
    }))
}

function apiUrl(profile) {
    return profile.base + "/WebUntis/jsonrpc_intern.do?school=" + encodeURIComponent(profile.school)
}

function auth(profile) {
    var now = Date.now()
    if (profile.anonymous || !profile.user)
        return {user: "#anonymous#", otp: 0, clientTime: now}
    if (!profile.secret)
        profile.secret = keyProvider(profile)
    if (!profile.secret)                // see rpc(): nothing is sent
        return {user: profile.user, otp: null, clientTime: now}
    return {user: profile.user, otp: otpProvider(profile.secret, now), clientTime: now}
}

// ------------------------------------------------------------- school search

function searchSchools(text, callback) {
    rpc(SCHOOLSEARCH_URL, "searchSchool", {search: text}, function (err, result) {
        if (err) {
            callback(err)
            return
        }
        var list = []
        var schools = result.schools || []
        for (var i = 0; i < schools.length; ++i) {
            var s = schools[i]
            list.push({
                displayName: s.displayName,
                loginName: s.loginName,
                address: s.address || "",
                base: baseOf(s)
            })
        }
        callback(null, list)
    })
}

function hostOf(url) {
    var m = /^(?:https?:\/\/)?([^\/:?#]+)/i.exec(url || "")
    return m ? m[1] : ""
}

function baseOf(info) {
    var url = (info.useMobileServiceUrlAndroid && info.mobileServiceUrl) ? info.mobileServiceUrl : info.serverUrl
    var host = hostOf(url)
    return host ? "https://" + host : ""
}

// Reads server and school from a pasted WebUntis address, e.g.
//   https://xyz.webuntis.com/WebUntis/?school=my-school#/basic/main
// Returns {base, loginName} or null.
function parseWebUntisAddress(text) {
    text = (text || "").replace(/^\s+|\s+$/g, "")
    var host = hostOf(text)
    if (!host || host.indexOf(".") < 0)
        return null
    var m = /[?&]school=([^&#]+)/i.exec(text)
    if (!m)
        return null
    var name
    try {
        name = decodeURIComponent(m[1].replace(/\+/g, " "))
    } catch (e) {
        name = m[1]
    }
    return {base: "https://" + host, loginName: name, displayName: name}
}

function demoSchool() {
    return {base: DEMO_BASE, loginName: "demo", displayName: "Demo"}
}

// -------------------------------------------------------------------- login

// school: {base, loginName, displayName}
// callback(err, {profile, masterData}); err.code == ERR_SECOND_FACTOR means a
// second-factor token is required (repeat the call with `token` set).
function login(school, user, password, token, callback) {
    var profile = {
        base: school.base,
        school: school.loginName,
        schoolName: school.displayName,
        user: user,
        secret: "",
        anonymous: false
    }
    var url = apiUrl(profile)

    var params = {userName: user, password: password}
    if (token)
        params.token = token

    rpc(url, "getAppSharedSecret", params, function (secretErr, secret) {
        if (secretErr && secretErr.code === ERR_SECOND_FACTOR) {
            callback(secretErr)
            return
        }
        // Fall back to "the password is the secret" (QR code key / SSO schools)
        profile.secret = secretErr ? password : secret

        fetchUserData(profile, function (err, data) {
            if (err) {
                // The error of the password attempt is the more helpful one,
                // unless the server simply has no such method.
                if (secretErr && secretErr.code !== ERR_METHOD_NOT_FOUND)
                    callback(secretErr)
                else
                    callback(err)
                return
            }
            callback(null, finishProfile(profile, data))
        })
    })
}

function loginAnonymous(school, callback) {
    var profile = {
        base: school.base,
        school: school.loginName,
        schoolName: school.displayName,
        user: "",
        secret: "",
        anonymous: true
    }
    fetchUserData(profile, function (err, data) {
        if (err)
            callback(err)
        else
            callback(null, finishProfile(profile, data))
    })
}

function fetchUserData(profile, callback) {
    rpc(apiUrl(profile), "getUserData2017", {
        elementId: 0,
        deviceOs: "AND",
        deviceOsVersion: "",
        auth: auth(profile)
    }, callback)
}

function finishProfile(profile, data) {
    var u = data.userData || {}
    profile.displayName = u.displayName || profile.user
    profile.rights = u.rights || []
    profile.elemId = u.elemId
    profile.elemType = u.elemType
    profile.children = u.children || []

    // A parent account shows the timetable of the first child.
    if (u.elemType === "PARENT" && profile.children.length > 0) {
        var child = profile.children[0]
        profile.elemId = child.id
        profile.elemType = "STUDENT"
        profile.displayName = child.firstName + " " + child.lastName
    }
    profile.masterDataTimestamp = (data.masterData && data.masterData.timeStamp) || 0
    return {profile: profile, masterData: data.masterData}
}

// ----------------------------------------------------------------- timetable

// fullMaster: send timestamp 0 so that the server returns all master data
// callback(err, {periods, masterData})
function getTimetable(profile, fromDate, toDate, fullMaster, callback) {
    rpc(apiUrl(profile), "getTimetable2017", {
        id: profile.elemId,
        type: profile.elemType,
        startDate: fromDate,
        endDate: toDate,
        masterDataTimestamp: fullMaster ? 0 : (profile.masterDataTimestamp || 0),
        timetableTimestamp: 0,
        timetableTimestamps: [],
        auth: auth(profile)
    }, function (err, result) {
        if (err) {
            callback(err)
            return
        }
        var periods = (result.timetable && result.timetable.periods) || []
        callback(null, {periods: periods, masterData: result.masterData})
    })
}

// ---------------------------------------------------------------- info centre

function getHomework(profile, fromDate, toDate, callback) {
    rpc(apiUrl(profile), "getHomeWork2017", {
        id: profile.elemId, type: profile.elemType,
        startDate: fromDate, endDate: toDate, auth: auth(profile)
    }, callback)
}

function getExams(profile, fromDate, toDate, callback) {
    rpc(apiUrl(profile), "getExams2017", {
        id: profile.elemId, type: profile.elemType,
        startDate: fromDate, endDate: toDate, auth: auth(profile)
    }, callback)
}

function getAbsences(profile, fromDate, toDate, callback) {
    rpc(apiUrl(profile), "getStudentAbsences2017", {
        startDate: fromDate, endDate: toDate,
        includeExcused: true, includeUnExcused: true, auth: auth(profile)
    }, callback)
}

function getMessages(profile, date, callback) {
    rpc(apiUrl(profile), "getMessagesOfDay2017", {date: date, auth: auth(profile)}, callback)
}

// Message bodies come as small HTML snippets.
function stripHtml(html) {
    return (html || "")
        .replace(/<br\s*\/?>/gi, "\n")
        .replace(/<\/(p|div|li)>/gi, "\n")
        .replace(/<(p|div|li)(\s[^>]*)?>/gi, "\n")
        .replace(/<[^>]+>/g, "")
        .replace(/&nbsp;/g, " ")
        .replace(/&lt;/g, "<")
        .replace(/&gt;/g, ">")
        .replace(/&quot;/g, "\"")
        .replace(/&#39;/g, "'")
        .replace(/&amp;/g, "&")
        .replace(/\n{3,}/g, "\n\n")
        .replace(/^\s+|\s+$/g, "")
}
