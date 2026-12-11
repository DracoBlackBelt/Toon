# Toon Calendar App

A QML app for the [Toon smart thermostat](https://www.quby.com/) that shows upcoming calendar events from any ICS URL (Google Calendar, iCloud, Office 365, public calendars) on the home screen tile and a paginated full-screen list.

## Features

- Displays the next 3 upcoming appointments on the home screen tile
- Full-screen paginated list of upcoming events (16 per page)
- Supports Google Calendar, iCloud, Office 365 and any public `.ics` URL
- Recurring events: daily, weekly (including specific weekdays), monthly, yearly
- Per-calendar color coding
- Appointment reminders as Toon notifications
- Configurable refresh interval
- Dim-state tile: shows title and date of next appointment, or all three events

## Installation

Copy the app files to your Toon device. The app lives in the unversioned directory `/qmf/qml/apps/calendar/`, and the Toon's old SSH server needs legacy options (`-O` because the device has no sftp-server, `ssh-rsa` for the host key):

```bash
scp -O -oHostKeyAlgorithms=+ssh-rsa *.qml *.js qmldir root@<toon-ip>:/qmf/qml/apps/calendar/
```

Example for this device (10.0.0.126):

```bash
scp -O -oHostKeyAlgorithms=+ssh-rsa *.qml *.js qmldir root@10.0.0.126:/qmf/qml/apps/calendar/
```

To apply changes, restart the Toon GUI (this restarts all apps):

```bash
ssh -oHostKeyAlgorithms=+ssh-rsa root@<toon-ip>
killall qt-gui
```

## Configuration

Calendars are configured in the settings file on the device, `/mnt/data/tsc/calendar.userSettings.json` (edit over ssh):

```json
{
    "Calendar_URL": [
        "https://calendar.google.com/calendar/ical/nl.dutch%23holiday%40group.v.calendar.google.com/public/basic.ics",
        "https://example.com/my-private-calendar.ics"
    ],
    "DimTileExtended": "No",
    "RefreshIntervalInMinutes": 60,
    "ShowColors": "Yes",
    "ShowNotifications": "Yes"
}
```

After editing the file, open the calendar settings screen on the Toon and press **Opslaan**: the file is re-read and all calendars are fetched again immediately.

On the Toon's settings screen you can:

- Remove a configured calendar (minus button)
- Toggle notifications, color coding, and dim-tile extended view
- Set the refresh interval (10–99 minutes via the UI; the app clamps hand-edited values to this range)

The old `ShowAnimation` key (birthday balloons) is no longer read or written; a leftover value in an existing settings file is ignored.

## Compatibility

Works on both Toon 1 and Toon 2 / NXT hardware. The app branches on the platform-provided `isNxt` boolean for layout differences between the two screen sizes.

## Version

Current version: **1.2.2-jh1** — see [Changelog.txt](Changelog.txt) for full history.
