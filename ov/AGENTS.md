# AGENTS.md

Canonical agent guide for this app.

## What this is

QML app for the Toon smart thermostat (ToonStore app `apps.ov`). Shows live bus/tram/metro departures for one configured stop on a tile and a full-screen list, with an on-screen destination filter. **Trains never show data** — see below. No build step, no tests, no linter, no CI — do not look for or add them.

Base is upstream ToonSoftwareCollective/ov **2.0.0 plus fork edits** (version `2.1.2-jh1`, upstream remote: `ov-upstream`). The fork rewrote the HTML parsers (bounded, guarded, no JSON-string building), added a 12 s fetch watchdog, and changed the tile to show the next 3 departures (mode header, line number right-aligned, destination elided, clean HH:MM + `delay` field). Deployed to the device 2026-12-11 and confirmed working by the user.

## Data source (drgl.nl) — the whole app is HTML scraping

All data comes from `https://drgl.nl` HTML parsed with fixed-offset `indexOf`/`substring` passes (`OvApp.qml` `decodeHaltes()` and `getOV()`). Any drgl.nl redesign silently breaks it:

- Halte search: `GET /searchengine?query=<text>` → list of `<a href="/stop/NL:S:...">` items; parser expects `tt-main-stoparea-title`, `<b>stoptype</b>`, naam after `</b>` with a `-17` offset.
- Departures: `GET https://drgl.nl<ovHalte>` (the stop's MAIN page). Bus/tram/metro pages embed the board server-side with class prefixes `ott-dep*`/`ott-lin*`/`ott-des*`/`ott-pro*` and `href="/journey/..."` anchors — that is exactly what the parser matches.
- **Train stations are JS-rendered** (`loadTrainDepartures()` fills an empty `#ott-main-departureboard`), so a stored train stop always yields zero departures. This matches the 2.0.0 changelog ("No train data....."). Do not "fix" train stops by editing the parser — the data isn't in the HTML.
- Both parsers were verified against live drgl.nl HTML on 2026-12-11 by replicating them in node (fixed-offset extraction of tijd/lijn/richting/vervoerder and href/stoparea/stoptype/naam works).

## Settings

Read via `FileIO`, written via XHR PUT to `/mnt/data/tsc/ov.userSettings.json`. Keys: `ovHalte` (path, e.g. `/stop/NL:S:30006001`), `stationFilter` (last search text), `filter` (destination filter), `screenTitle`.

- **`screenTitle` is load-bearing for the tile**: `OvScreen.qml` derives `depMode` from `app.screenTitle.substring(0,3)` via `getMode()` — `Bus`→Bus, `Met`→Metro, `Tra`→Tram, `Vee`→Boot, anything else shows `?`. Current device value: `Tramhalte Surinameplein`.
- drgl.nl's search HTML has an **empty stoptype** for some stops (`<b></b>`, e.g. Surinameplein), so UI-picked stops get a title like `" Surinameplein"` (leading space, mode `?`). Pick stops by writing the settings file over ssh with a hand-written `screenTitle` instead of using the settings screen.
- In-code defaults only apply to devices with no valid settings file. Device config beats code config.

## Non-obvious code facts

- ~700 lines total, 8 QML files. `OvApp.qml` holds all state (`departures`, `haltes`, `tileDepartures`, settings props), both XHR fetchers, the parsers, and the 2-minute refresh `Timer` plus the 12 s `ovFetchWatchdog`. `init()` does the widget registration (tile, screen, settings screen, systray icon).
- **The tile is computed in `app.updateTileDepartures()`** after every `getOV()`: first 3 departures passing the destination filter, as `tileDepartures` rows `{tijd (clean HH:MM), delay (suffix or ""), lijn, richting, mode}`; `OvTile.qml` renders them in a Repeater column. The old screen-delegate writeback (`initTile`/`colorTime()`) is gone — do not reintroduce it.
- **Parsing**: `fieldAfter()` extracts `<tag>value<` between guarded indices and returns `null` on any miss (the upstream fixed-offset code produced garbage on missing tags and could loop forever via `indexOf('>')` on a clamped -1). `decodeEntities()` handles `&#x27; &quot; &amp; &bull; &nbsp; &#160; &ndash;` (order matters: `&amp;` last). Rows are built as real JS objects — never go back to JSON-by-string-concatenation.
- **Watchdog**: `xhr.timeout` is unreliable on this Qt5 build; `ovFetchWatchdog` (12 s) aborts the in-flight request and keeps the last data. Keep it proportional if the refresh interval changes.
- **Tile geometry**: Toon 2 tile is ~212 px tall. The departure column starts at 34 px and is 3×32 px rows + 2×8 px spacing (ends ~146 px); the stop-name label sits at the bottom (~169 px down). Keep that clearance when touching `OvTile.qml` — bigger rows will collide with the label.
- `EditTextLabel4421.qml` is the shared custom input widget copy — mirror changes to other apps' copies, don't dedupe.
- `lang/lang_nl_NL.qm` is effectively empty (136 bytes); UI strings are Dutch source text.
- Departure time coloring: green unless the tijd contains `+` (delay), then red.

## Deploy / verify

Device layout: `/qmf/qml/apps/ov` is a **SYMLINK** to `/qmf/qml/apps/ov-2.1.2-jh1`. Deploy through the symlink path; never delete the versioned dir.

```bash
scp -O -r -oHostKeyAlgorithms=+ssh-rsa *.qml qmldir version.txt drawables root@<toon-ip>:/qmf/qml/apps/ov/
ssh -oHostKeyAlgorithms=+ssh-rsa root@<toon-ip> killall qt-gui
```

- `-r` is required because `drawables/` is a directory (a plain `drawables` arg fails with "not a regular file" and aborts the copy). No `*.js` glob — all JS is inline in QML.
- After deploy: md5-compare files local vs device, back up `/mnt/data/qmf/config/config_qt-gui.xml` before any `killall qt-gui` (existing backup: `.bak-ov-setup`).
- The app loads via the normal tsc custom-app path: the dir must exist on the device AND the name+version must be listed in `/mnt/data/tsc/toonstore.oldRepoInfo.json` (`ov 2.0.0` is already listed).
- Verify: Qt5 qmllint (`/usr/lib/qt5/bin/qmllint`, all files clean upstream); there is no local QML runtime — parser changes can be sanity-checked in node by brace-extracting `decodeHaltes`/`getOV` logic and running it against a fetched drgl.nl page.

## Upstream sync

`git fetch ov-upstream tag <tag>` then compare **per-file hashes** (`git cat-file -p <tag>:<file> | sha1sum` vs `sha1sum ov/<file>`) — a pathspec diff against the tag shows the whole dir as inserted and proves nothing.
