# Toon Boilerstatus App

A QML app for the [Toon smart thermostat](https://www.quby.com/) that shows live boiler parameters (read from the Toon's own rra databases) as a dashboard tile. Distributed via ToonStore as `apps.boilerstatus`.

## Features

- Boiler status tile: room/boiler temperature, boiler in/out temperatures, water pressure — and, in dim mode, either the water pressure or the relative burner modulation level (tap the tile to toggle)
- A second tile showing how many minutes the boiler has burned today (on/off-controlled boilers only)

## Installation

Deploy to the versioned app dir on the device (the unversioned `/qmf/qml/apps/boilerstatus` is a symlink to it). The Toon's old SSH server needs legacy options (`-O` — no sftp-server on device, `ssh-rsa` for the host key):

```bash
scp -O -r -oHostKeyAlgorithms=+ssh-rsa *.qml qmldir version.txt drawables root@<toon-ip>:/qmf/qml/apps/boilerstatus/
ssh -oHostKeyAlgorithms=+ssh-rsa root@<toon-ip> killall qt-gui
```

## Configuration

The pressure/modulation toggle is stored as `showPressureInDimState` in `/qmf/qml/apps/boilerstatus/showPressureInDimState.txt` on the device — there is no settings JSON; tap the tile to switch.

This app has no separate `AGENTS.md` yet; the platform rules in the root [AGENTS.md](../AGENTS.md) apply.
