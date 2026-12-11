# Toon Buienradar App

A QML app for the [Toon smart thermostat](https://www.quby.com/) that shows the current Buienradar.nl weather as a single dashboard tile, in normal and dim mode. Distributed via ToonStore as `apps.buienradar`.

## Features

- Main weather tile: temperature, wind, air pressure/humidity and a condition icon (separate icon sets for normal and dim mode)
- Weather data refreshes every 10 minutes
- Writes the current temperature to `/var/volatile/tmp/actualBuienradarTemp.txt` for the companion TemperatureLogger app

Trimmed fork: the regen tile, sunrise/sunset tile, all detail/radar/forecast/station screens, menu entry and tray icon were removed in 9.1.12-jh1 — everything the tile itself doesn't need. The tile is not clickable.

## Installation

Unlike most Toon apps, this one must be deployed to the **unversioned** path `/qmf/qml/apps/buienradar/` — the weather icons are loaded from an absolute path — and the `drawables/` folder is required on device. The Toon's old SSH server needs legacy options (`-O` because the device has no sftp-server, `ssh-rsa` for the host key):

```bash
scp -O -r -oHostKeyAlgorithms=+ssh-rsa *.qml *.js qmldir drawables root@<toon-ip>:/qmf/qml/apps/buienradar/
```

To apply changes, restart the Toon GUI (this restarts all apps):

```bash
ssh -oHostKeyAlgorithms=+ssh-rsa root@<toon-ip>
killall qt-gui
```

## Configuration

The weather station is read from `selectedStation` in `/mnt/data/tsc/buienradar.userSettings.json` on the device (station id, e.g. `6240` = Schiphol). There is no on-screen station picker anymore; edit the JSON over ssh if you want another station.

## Compatibility

Works on both Toon 1 and Toon 2 / NXT hardware (layout branches on the platform-provided `isNxt` boolean).

## Version

Current version: **9.1.12-jh1** — see [Changelog.txt](Changelog.txt) for full history.
