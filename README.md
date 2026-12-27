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
2. The app stores that key (not the password) in Sailfish Secrets. Every later
   request carries `auth = {user, otp, clientTime}` with `otp` = TOTP(key,
   clientTime).
3. If step 1 is refused (typically schools that use Microsoft sign-in), the
   text in the password field is used as the key itself, so the QR secret
   still works as a fallback.

Schools whose servers answer `-8519` need a second-factor code; the sign-in
page shows an extra field then.

A **demo** button signs in anonymously on BetterUntis' public test server
(random lessons) - handy for trying the app without an account.

## Features

Made for student accounts; tested with the demo student and with a
real school's class account. A parent account would show the first child's
timetable (not tested). The second-factor sign-in is implemented but has not
been tried against a real school.

| | |
|---|---|
| Sign-in | user name and password, no QR code; school search or pasted WebUntis address; second-factor code if the school asks for one; QR secret as fallback; demo mode |
| Key storage | the access key is kept in Sailfish Secrets (encrypted, bound to the device lock), not in the app's database; keys saved by older versions move there on the first start |
| Timetable | whole week or 1-4 days; swipe left/right for the next/previous week or day; tap a day header for that day; menu entry Day view / Week view; go to date; offline cache of the weeks you have seen; current-time marker; double lessons joined; tap a lesson for details |
| Lesson states | cancelled (struck through), changed, exam; substituted teachers and rooms ("instead of ..."); lesson topic, substitution and info texts; homework and exam notes of a lesson |
| Parallel lessons | lessons at the same time are shown side by side and widen into free space; from 5 at once (adjustable 3-10, or off) they become one "N lessons" block that opens a list |
| Personal timetable | choose which subjects and groups appear (Settings > Visible subjects, "Hide all" / "Show all"), or hide a subject from its lesson page - useful for class accounts, which list every group |
| Colours | the school's colours as sent by the server by default (per lesson state, with readable text); own colours with opacity for regular / exam / changed / cancelled lessons; past and future day background; time marker colour; one-tap reset |
| Layout | lesson height; hour range (first and last lesson to show, optional renumbering from 1); font sizes; corner radius; bold subjects; centred text; hide lesson numbers and times; hide cancelled lessons; join double lessons |
| Info centre | exams, messages of the day, homework, absences. Which of these have data depends on the school: if a school keeps homework or absences on another platform, those pages stay empty or say that the server does not offer them |
| Cover | the next lesson, taken from the saved week (no network) |
| Languages | English, German |

Not (yet) ported from BetterUntis: notifications, auto-mute, widgets, other
people's timetables (teachers, rooms, classes), several accounts, editing
data (absences, lesson topics).

## Release notes

Newest first. The version is set once, in `Version:` of
`rpm/harbour-schoolplan.spec`, and raised for every package that is handed
out, so that it installs as an upgrade.

### 0.5.8

* **Added:** every page turns to landscape, not only the timetable, the lesson
  and group pages and the settings.
* **Fixed:** the colour picker opens with the current colour, and typing a
  colour code works.

### 0.5.6

* **Fixed:** the week arrows in the header work while a week has no lessons.

### 0.5.4, 0.5.5

* **Added:** tapping the title opens a date picker; "Go to date" and "Today"
  share one menu entry.
* **Changed:** About page in the common layout, opened from "About School
  Plan" in the settings menu.
* **Changed:** settings and data folders use the organization name
  `io.github.trullof`; the package moves the old folders once.

### 0.5.2

* **Changed:** the access key is never kept in plain text; if Sailfish Secrets
  cannot hand it out, the account stays and the app tries again.
* **Fixed:** requests to a server that does not answer end after 30 seconds.

### 0.5.1

* **Changed:** new app icon in Sailfish style.

### 0.5

* **Changed:** the access key is stored in Sailfish Secrets instead of the
  app's SQLite file. Existing installations move the key automatically on the
  first start; signing out deletes it from the store. After the update
  Sailfish asks once to allow the new "Secrets" permission; accept it, or the
  key stays in the app's storage as before.
* **Documented:** homework and absences depend on the school keeping that data
  in WebUntis.

### 0.4

* **Added:** many parallel lessons are shown as one group block. Where at
  least 5 lessons (adjustable, Settings > Timetable) happen at the same time,
  such as the 14 clubs of a class account on one afternoon, the lessons inside
  that stretch become a single "N lessons" block; tapping it lists them. The
  Android app cannot draw this many side by side and leaves such a day empty
  in portrait.
* **Added:** personal timetable. Settings > Timetable > Visible subjects
  chooses which subjects and groups appear (pull down for "Hide all" and
  switch on only yours); a lesson's detail page has "Hide this subject".
  Useful for class accounts, which list the lessons of every group.

### 0.3

* **Added:** hour range setting like in the Android app: choose the first and
  last lesson number to show (Settings > Timetable) and optionally renumber the
  shown hours from 1. Lessons outside the range are not displayed, which also
  explains why the Android app can show fewer lessons than this one when it
  has a range or "hide cancelled lessons" set.

### 0.2

* **Fixed:** question marks instead of subject, teacher and room names, and
  lesson colours that did not match the school. Some schools do not send these
  names in the sign-in data; they come with the timetable response. The app
  now merges that master data into its stored data on every load.
* **Changed:** the colours the school's server sends are now the default
  (still switchable per lesson state in Settings). Text colour is chosen for
  readability when the server's text colour does not contrast with the
  background.
* **Added:** swipe left/right to go to the next/previous week or day.
* **Added:** tap a day header to see only that day, and a Day view / Week view
  entry in the pull-down menu. The "Days shown" setting still applies.
* **Added:** the About page shows the installed version.
* **Changed:** the project is licensed GPL-3.0-or-later; the README, About
  page and spec credit BetterUntis and harbour-webuntis (see above).
* Unknown teachers and rooms are shown empty instead of `?`.

### 0.1

First version.

* Sign in with user name and password, without a QR code (the QR secret still
  works as a fallback); school search or pasted WebUntis address; demo mode.
* Timetable for a week or 1-4 days with offline cache, joined double lessons,
  parallel lessons side by side, substitutions, cancelled and exam lessons and
  a current-time marker.
* Colours per lesson state with opacity, school colours, past/future day
  backgrounds, marker colour; layout and font settings.
* Homework, exams, absences and messages of the day (homework and absences
  could not be checked against a real school yet).
* Cover showing the next lesson; English and German.

## Build

Needs the Sailfish SDK (`sfdk`), target `SailfishOS-5.2.0.23-aarch64`:

```
sfdk build            # -> RPMS/harbour-schoolplan-<version>-1.aarch64.rpm
sfdk build-shell lupdate harbour-schoolplan.pro   # after changing qsTr() strings
```

Install on the phone: `devel-su pkcon install-local harbour-schoolplan-<version>-1.aarch64.rpm`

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

* The access key is kept in **Sailfish Secrets** (encrypted, bound to the
  device lock; `SecretStore` in `src/`, permission `Secrets` in the desktop
  file), not in the app's SQLite file. The saved profile only records that the
  key is in the store. A key saved in plain text by an older version is moved
  into Sailfish Secrets on the first start. If the secrets service is not
  available, a new sign-in is refused (never plain text). If the key cannot be
  read, the account stays, the saved timetable is shown and every reload tries
  again; after a secrets reset, sign out in the settings and sign in again.
* Times from WebUntis look like `2026-11-23T07:45Z` but are **local school
  time**; the `Z` must be ignored. `Timetable.js` never converts time zones.
* QML's `XMLHttpRequest` cannot set `User-Agent`; the C++ network manager
  does, because some servers (including the demo) reject script-like agents.
* Homework and absence requests follow BetterUntis' schemas. They only work
  for schools that keep this data in WebUntis; some schools use another
  platform for it. There the pages show "Your school's server does not offer
  this." or the server's own message. The demo server does not implement them
  either.

## Testing on the emulator

```
sfdk -c target=SailfishOS-5.2.0.23-i486.default build
sfdk -c target=SailfishOS-5.2.0.23-i486.default -c device="Sailfish OS Emulator 5.2.0.23" deploy --sdk
```

QML warnings and `console.log` only reach stdout with `QT_LOGGING_TO_CONSOLE=1`;
start the app with `sailjail -p harbour-schoolplan.desktop /usr/bin/harbour-schoolplan`
to keep the real sandbox. qmake builds in the source tree, so delete
`Makefile`, `*.o` and `moc_*.cpp` before switching between the i486 and
aarch64 targets.

Keep only one architecture in `RPMS/` before `sfdk deploy` (it installs every RPM it finds,
and the wrong architecture makes the whole deploy fail). Raise `Version:` in the spec for every package you hand out, so that it installs as an upgrade.
