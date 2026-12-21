# Home Assistant Radio Suite

MPV internet radio controller for Debian/Linux with MQTT control, playback state, and Home Assistant MQTT Discovery.

## Release

This repository currently provides the **v1.3.0 review archive**. Download the ZIP from the repository and extract it to access the project files:

[Download radio-suite-v1.3.0-review-20261213.zip](radio-suite-v1.3.0-review-20261213.zip)

The archive contains the Bash scripts, example configuration, documentation, Home Assistant/OpenHASP examples, and the GPL license text.

## Features

- Start, stop, and inspect MPV playback.
- Control volume, mute, pause, and station selection.
- Receive MQTT commands and publish playback state.
- Publish Home Assistant MQTT Discovery entities for radio status, station, title, volume, and transport controls.
- Watch MPV state and publish changes.

## Requirements

- Debian 12 Bookworm or compatible Linux system.
- Bash, MPV, `jq`, `socat`, `mosquitto_pub`, `mosquitto_sub`, `flock`, `awk`, and standard GNU utilities.
- An ALSA device or another configured MPV audio output for playback.
- A configured MQTT broker for MQTT and Home Assistant integration.

## Installation

The supplied watcher and backup scripts expect the installation path `/home/ha/radio`.

1. Extract the archive and copy its contents to `/home/ha/radio`.
2. Copy `config/radio.conf.example` to `config/radio.conf` and `config/mqtt.conf.example` to `config/mqtt.conf`.
3. Edit the local configuration files for your stations and MQTT broker. Keep populated configuration files private; do not commit them.
4. Set script permissions with `chmod 750 bin/*.sh` and make sure the service account can write to `run/`, `logs/`, `state/`, and `backups/`.
5. Run `bin/common.sh --selftest` to check dependencies and local configuration.

This release does not include a systemd unit. Configure service startup separately if needed.

## Testing

The v1.3.0 review included Bash syntax checks, station-file validation, MPV IPC start/status/state/stop smoke checks, a self-test, and a short ALSA tone playback check. MQTT broker publishing/subscription and Home Assistant Discovery were not validated end to end; see `docs/TEST-REPORT.md` in the archive.

## Security

The archive contains example configuration only. Never publish live MQTT credentials or populated configuration files. The backup script can include configuration and credentials in its archives; treat those backups as private.

## License

Licensed under the [GNU General Public License v3.0 or later](https://www.gnu.org/licenses/gpl-3.0.html) (GPL-3.0-or-later). The complete license text is included in the archive as `LICENSE`.
