# School Plan (`harbour-schoolplan`)

An unofficial WebUntis client for **students** on Sailfish OS.

## Origin, credits and licence

School Plan is released under the **GNU General Public License v3.0 or later**
(see `LICENSE`).

It is an independent implementation (QML/JavaScript/C++) and contains no source
code copied from other projects. It builds on the work of two open source
projects, which are gratefully acknowledged:

* **[BetterUntis](https://github.com/SapuSeven/BetterUntis)** by SapuSeven,
  licensed under GPL-3.0. Its open source showed how the WebUntis mobile
  interface works (sign-in with `getAppSharedSecret`, TOTP-signed requests,
  data formats), and the app follows its behaviour for lesson colours and
  states, merging of lessons and the timetable settings. Because the logic is
  that close, this project uses the same licence (GPL-3.0-or-later).
  The demo mode uses BetterUntis' public test server.
* **[harbour-webuntis](https://github.com/smatkovi/harbour-webuntis)** by
  smatkovi (its package declares the MIT licence) for the idea of a native
  Sailfish OS WebUntis client and the manual school address fallback. No code
  was taken from it.

If you reuse parts of School Plan, keep the GPL-3.0-or-later terms and these
credits. WebUntis and Untis are trademarks of Untis GmbH; this app is
unofficial and not affiliated with them.

## Sign in without a QR code

Choose your school, enter the normal WebUntis **user name and password**.

How it works (same as BetterUntis):

1. The app calls `getAppSharedSecret(userName, password)` on the school's
   `jsonrpc_intern.do`. The server answers with the app's secret key, the
   same one the QR code of the Untis app contains.
2. The app stores that key (not the password). Every later request carries
   `auth = {user, otp, clientTime}` with `otp` = TOTP(key, clientTime).
3. If step 1 is refused (typically schools that use Microsoft sign-in), the
   text in the password field is used as the key itself, so the QR secret
   still works as a fallback.

Schools whose servers answer `-8519` need a second-factor code; the sign-in
page shows an extra field then.

A **demo** button signs in anonymously on BetterUntis' public test server
(random lessons) - handy for trying the app without an account.

## Features

| | |
|---|---|
| Timetable | whole week or 1-4 days (swipe left/right for the next/previous week or day, tap a day header for that day, menu: Day/Week view), offline cache, today marker, double lessons joined, parallel lessons side by side, tap for details |
| Changes | cancelled / changed / exam lessons, substituted teachers and rooms ("instead of ..."), lesson, substitution and info texts |
| Colours | **school colours (as sent by the server) by default**, switchable per lesson state; own colour for regular / exam / changed / cancelled lessons (with opacity) where they are off; past and future day background, time marker colour, one-tap reset |
| Layout | lesson height, font sizes, corner radius, bold subjects, centred text, hide lesson numbers, hide cancelled lessons |
| Info centre | homework, exams, absences, messages of the day |
| Cover | next lesson (from the saved week, no network) |
| Languages | English, German |

Not (yet) ported from BetterUntis: notifications, auto-mute, widgets, other
people's timetables (teachers, rooms, classes), several accounts, editing
data (absences, lesson topics).

## Build

Needs the Sailfish SDK (`sfdk`), target `SailfishOS-5.0.0.62-aarch64`:

```
/c/SailfishOS/bin/sfdk build            # -> RPMS/harbour-schoolplan-0.2-1.aarch64.rpm
/c/SailfishOS/bin/sfdk build-shell lupdate harbour-schoolplan.pro   # after changing qsTr() strings
```

Both `rpm/harbour-schoolplan.spec` and `.sfdk/spec` must stay identical.

Install on the phone: `devel-su pkcon install-local harbour-schoolplan-0.2-1.aarch64.rpm`

## Layout

```
src/                C++: TOTP helper (HMAC-SHA1), network manager that sets the User-Agent
qml/js/Untis.js     JSON-RPC client: school search, login, timetable, info centre
qml/js/Timetable.js master data lookup, time grid, lesson conversion, merging, overlap layout, date maths
qml/js/Config.js    setting defaults
qml/js/Db.js        key/value storage (QtQuick.LocalStorage)
qml/components/     AppState (singleton), WeekView, ColorDialog, ColorRow, SettingSwitch
qml/pages/          Login, SchoolSearch, Timetable, Period, InfoCenter, InfoList, Settings, About
```

Qt 5.6 on Sailfish means ES5 JavaScript only (no `let`, `const`, arrow
functions, template strings) and no inline QML components.

## Things worth knowing

* The access key is kept in the app's private SQLite storage
  (`~/.local/share/org.schoolplan/harbour-schoolplan/`). Moving it to
  Sailfish Secrets would be a sensible hardening step.
* Times from WebUntis look like `2026-11-23T07:45Z` but are **local school
  time**; the `Z` must be ignored. `Timetable.js` never converts time zones.
* QML's `XMLHttpRequest` cannot set `User-Agent`; the C++ network manager
  does, because some servers (including the demo) reject script-like agents.
* Homework and absence requests follow BetterUntis' schemas but could only be
  checked against the demo server, which does not implement them. Their pages
  show the server's error message if a school does not support them.

## Testing on the emulator

```
sfdk -c target=SailfishOS-5.0.0.62-i486.default build
sfdk -c target=SailfishOS-5.0.0.62-i486.default -c device="Sailfish OS Emulator 5.0.0.62" deploy --sdk
```

QML warnings and `console.log` only reach stdout with `QT_LOGGING_TO_CONSOLE=1`;
start the app with `sailjail -p harbour-schoolplan.desktop /usr/bin/harbour-schoolplan`
to keep the real sandbox. qmake builds in the source tree, so delete
`Makefile`, `*.o` and `moc_*.cpp` before switching between the i486 and
aarch64 targets.

Keep only one architecture in `RPMS/` before `sfdk deploy` (it installs every RPM it finds,
and the wrong architecture makes the whole deploy fail). Raise `Release:` (or `Version:`, together with
`SCHOOLPLAN_VERSION` in the `.pro`) in both spec files for every package you hand out, so that it installs as an upgrade.
