# AGENTS.md

Canonical agent guide for this app.

## What this is

QML app for the Toon smart thermostat (ToonStore app `apps.buienradar`), **trimmed fork 9.1.12-jh1**: a single weather tile with a lit state and a dim state. Everything else was removed on 2026-12-11 (user decision, they only used the two tile states): the regen tile, sunrise/sunset tile, all screens (details, station picker, actual radar, lon/lat editor, full forecast), the menu item, the tray icon, the 5-minute rain-forecast data loop, the shared `EditTextLabel4421.qml` copy, `StationFilterDelegate.qml`, and 9 unused drawables (`DimHail*`, `DimRainHail.png`, `DimSnowDay/Night.png`, `buienradar.png`, `buienradarTray.png`, `edit.png`). The tile is not clickable. No build step, no tests, no linter, no CI — do not look for or add them. Part of the `Toon` monorepo (github.com/DracoBlackBelt/Toon); per-app git history preserved at the repo root.

## Deploy / verify

```bash
scp -O -r -oHostKeyAlgorithms=+ssh-rsa *.qml *.js qmldir drawables root@<toon-ip>:/qmf/qml/apps/buienradar/
ssh -oHostKeyAlgorithms=+ssh-rsa root@<toon-ip> killall qt-gui
```

- **`/qmf/qml/apps/buienradar` is a SYMLINK to the live versioned dir** (e.g. `buienradar-9.1.12-jh1`) — deploy through the symlink path (it lands in the real dir) and never delete the versioned dir: it IS the app (deleting the then-live dir on 2026-12-11 broke the app until restored from this repo). `BuienradarApp.qml` (`icoonimageDim = BuienradarJS.parseWeatherIdAndText(...)`) loads dim-mode weather icons via the absolute path `file:///qmf/qml/apps/buienradar/drawables/...`, which resolves through the symlink — keep the symlink in place.
- Fork version bump: `mv` the old versioned dir to the new name and `ln -sfn` the symlink onto it (tsc discovery tolerates the drift as long as the app NAME is in `toonstore.oldRepoInfo.json`). When files were DELETED, also `rm` them in the live dir — scp never deletes.
- `-O` (no sftp-server on device) and `+ssh-rsa` (old host key) are both required.
- No local way to run QML; verify by careful reading + Qt5 `qmllint`. Pure helpers in `buienradar.js` can be brace-extracted and sanity-checked with `node` (load via indirect eval `(0,eval)(src)`, set `globalThis.i18n`).

## Architecture

- `BuienradarApp.qml` — central `App`: shared state, the single HTTP loop, settings read, widget registration (in `function init()`, NOT `Component.onCompleted`). `BuienradarTile.qml` reads `app.<prop>`.
- One data loop: `updateBuienradar()` every 10 min (`interval: 600000`) fetches `https://data.buienradar.nl/2.0/feed/json`, fills the tile properties and builds the dim-mode icon path. Bounded by a one-shot watchdog `Timer` (`buienradarWatchdog`, 90 s, aborts `p.pendingBuienradar`) — `xhr.timeout` is unreliable on this Qt5 build. (The old 5-min `updateRegenkans()` loop and `regenWatchdog` died with the regen tile.)
- `buienradar.js` — format helpers (`formatTemp`, `formatWind`, `formatZin`, `formatLuchtdruk`) and `parseWeatherIdAndText()` + `determineNight()`, which pick the dim-mode icon from the `Dim<Condition>.png` files in `drawables/` (only reachable via the absolute path, see Deploy). The lit-state tile icon comes from the **firmware's** `qrc:/tsc/<weathercode>.png`, not from `drawables/`.
- Station: only `selectedStation` (station id) is read from settings; the station arrays are still rebuilt each fetch because the tile shows the station name via `stationArray[indexStation]`.

## Platform rules (apply to every file here)

- **ES5 only** — Qt5 JavaScriptCore: `var`, no `let`/`const`, no arrow functions, no template strings, no ES6 methods.
- **No fetch API** — all HTTP and file writes via `XMLHttpRequest`. `timeout` support on the device is unreliable: bound long fetches with `Timer`s.
- Settings read via `FileIO` from `/mnt/data/tsc/buienradar.userSettings.json`. Nothing in the app writes settings anymore (no screens). `selectedLatitude`/`selectedLongitude` keys are dead but still present in the device file — harmless, ignore them.
- Sizes/margins branch on `isNxt` (true = Toon 2/NXT, false = Toon 1); colors: `(typeof dimmableColors !== 'undefined') ? dimmableColors.X : colors.X`.
- UI strings are Dutch, wrapped in `qsTr()`; `lang/*.qm` are compiled translations. There are no `.ts` sources in the repo — orphaned `.qm` entries after string removal are harmless.

## Gotchas

- The app writes the current temperature to `/var/volatile/tmp/actualBuienradarTemp.txt` for the external TemperatureLogger app — don't remove or rename that side effect.
- `determineNight()` expects `tijdnu` as a short `"HH:MM"` string (from `i18n.dateTime(..., i18n.time_yes)`), not an ISO datetime — feeding it a full timestamp silently returns wrong results (it parses the date as minutes).
- `formatTemp()` renames station "Schiphol" to "Amsterdam" on the tile — intentional.

## Releases

Bump `version.txt` (single line, e.g. `9.1.12-jh1`) and prepend a brief block to `Changelog.txt` together when changing behavior.
