# Home Assistant Radio Suite

A Bash and MPV internet radio controller for Debian/Linux, with MQTT control, playback state, and Home Assistant MQTT Discovery.

## Version

**1.3.0** — see [`VERSION`](VERSION) and [`CHANGELOG.md`](CHANGELOG.md).

## Features

- Start and stop MPV playback and inspect playback state.
- Select stations and control volume, mute, pause, and resume.
- Publish playback state over MQTT and receive MQTT commands.
- Expose radio controls and state through Home Assistant MQTT Discovery.
- Watch MPV state and publish changes.

## Screenshots

The screenshots show the radio playing TOK FM on the plate1 panel and in Home Assistant.

| plate1 panel | Home Assistant |
| --- | --- |
| ![Radio playing on plate1](docs/screenshots/plate1-radio.png) | ![Radio controls and playback state in Home Assistant](docs/screenshots/home-assistant-radio.png) |

## Requirements

Debian 12 or compatible Linux, Bash, MPV, jq, socat, `mosquitto_pub`, `mosquitto_sub`, `flock`, `awk`, and standard GNU utilities. An ALSA output device or another configured MPV audio output is required for playback.

## Installation

The current watcher and backup scripts expect the installation directory `/home/ha/radio`. Install there unless those scripts are adjusted.

1. Copy the project to `/home/ha/radio`.
2. Copy `config/radio.conf.example` to `config/radio.conf` and `config/mqtt.conf.example` to `config/mqtt.conf`.
3. Set local broker values in those files and restrict access to the service account with `chmod 600`. Never commit populated configuration files.
4. Mark scripts executable with `chmod 750 bin/*.sh` and ensure the service account can write `run/`, `logs/`, `state/`, and `backups/`.
5. Run `bin/common.sh --selftest` after configuration. This checks dependencies and local configuration; it does not prove broker or Home Assistant connectivity.

No systemd unit is included in this snapshot. Configure service startup separately for the target host.

## Test report

See [`docs/TEST-REPORT.md`](docs/TEST-REPORT.md) for the Debian checks and the manual MQTT and device verification recorded on 2026-12-21. Home Assistant Discovery publishing and cleanup were not run during that session because the script uses fixed production entity identifiers.

## Security

The backup script archives the installation configuration, which can include MQTT credentials. Treat generated archives as private and do not commit them. The `.gitignore` excludes live configuration, runtime state, logs, backups, and archive files. The release package contains placeholders only.

## License

Licensed under the GNU General Public License version 3, or (at your option) any later version (GPL-3.0-or-later). See [`LICENSE`](LICENSE).
