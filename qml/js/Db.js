.pragma library
.import QtQuick.LocalStorage 2.0 as LS

// Small key/value store on top of QtQuick.LocalStorage (SQLite in the app's
// sandbox: ~/.local/share/<organisation>/<app>/QML/OfflineStorage).

var _db = null

function db() {
    if (_db)
        return _db
    _db = LS.LocalStorage.openDatabaseSync("schoolplan", "", "School Plan", 10 * 1024 * 1024)
    _db.transaction(function (tx) {
        tx.executeSql("CREATE TABLE IF NOT EXISTS kv (key TEXT PRIMARY KEY, value TEXT)")
    })
    return _db
}

function getRaw(key) {
    var result = null
    db().readTransaction(function (tx) {
        var rs = tx.executeSql("SELECT value FROM kv WHERE key = ?", [key])
        if (rs.rows.length > 0)
            result = rs.rows.item(0).value
    })
    return result
}

function setRaw(key, value) {
    db().transaction(function (tx) {
        tx.executeSql("INSERT OR REPLACE INTO kv (key, value) VALUES (?, ?)", [key, value])
    })
}

function remove(key) {
    db().transaction(function (tx) {
        tx.executeSql("DELETE FROM kv WHERE key = ?", [key])
    })
}

function removeLike(pattern) {
    db().transaction(function (tx) {
        tx.executeSql("DELETE FROM kv WHERE key LIKE ?", [pattern])
    })
}

function getJson(key, fallback) {
    var raw = getRaw(key)
    if (raw === null)
        return fallback
    try {
        return JSON.parse(raw)
    } catch (e) {
        return fallback
    }
}

function setJson(key, value) {
    setRaw(key, JSON.stringify(value))
}

// All stored user settings as {name: value}
function loadSettings() {
    var out = {}
    db().readTransaction(function (tx) {
        var rs = tx.executeSql("SELECT key, value FROM kv WHERE key LIKE 's:%'")
        for (var i = 0; i < rs.rows.length; ++i) {
            var row = rs.rows.item(i)
            try {
                out[row.key.substring(2)] = JSON.parse(row.value)
            } catch (e) {
            }
        }
    })
    return out
}

function saveSetting(name, value) {
    setRaw("s:" + name, JSON.stringify(value))
}

function deleteSetting(name) {
    remove("s:" + name)
}

function keysLike(pattern) {
    var out = []
    db().readTransaction(function (tx) {
        var rs = tx.executeSql("SELECT key FROM kv WHERE key LIKE ? ORDER BY key", [pattern])
        for (var i = 0; i < rs.rows.length; ++i)
            out.push(rs.rows.item(i).key)
    })
    return out
}
