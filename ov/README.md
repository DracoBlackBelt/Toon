# Toon OV App

A QML app for the [Toon smart thermostat](https://www.quby.com/) that shows live bus/tram/metro departures for one configured stop (data scraped from [drgl.nl](https://drgl.nl)), as a dashboard tile and a full-screen departures list with an on-screen destination filter. Distributed via ToonStore as `apps.ov`. **Train stops show no data** — drgl.nl renders train boards with JavaScript, so the HTML contains nothing to parse.

## Features

- Departures tile: next 3 departures passing the destination filter (mode header, line number, clean HH:MM; delayed departures in red)
- Full-screen list for the configured stop with an on-screen destination filter
- Refreshes every 2 minutes; a 12 s watchdog keeps the last data when a fetch hangs
- Robust HTML parsing: bounded, guarded offsets; no JSON built by string concatenation

## Installation

Deploy to the versioned app dir on the device (the unversioned `/qmf/qml/apps/ov` is a symlink to it). The Toon's old SSH server needs legacy options (`-O` — no sftp-server on device, `ssh-rsa` for the host key):

```bash
scp -O -r -oHostKeyAlgorithms=+ssh-rsa *.qml qmldir version.txt drawables root@<toon-ip>:/qmf/qml/apps/ov/
ssh -oHostKeyAlgorithms=+ssh-rsa root@<toon-ip> killall qt-gui
```

Back up `/mnt/data/qmf/config/config_qt-gui.xml` before restarting the GUI.

## Configuration

Settings live in `/mnt/data/tsc/ov.userSettings.json` on the device: `ovHalte` (stop path, e.g. `/stop/NL:S:30006001`), `stationFilter`, `filter` (destination filter) and `screenTitle`. Prefer editing the JSON over ssh: drgl.nl's search gives some stops an empty stoptype, and `screenTitle` is load-bearing — its first 3 characters pick the transport mode shown on the tile (`Bus`, `Met(ro)`, `Tra(m)`, `Vee(boot)`).

See [AGENTS.md](AGENTS.md) for the developer guide.
