# v1.3.0 Debian test report

## Environment

- Debian GNU/Linux 12 (Bookworm)
- Bash 5.2.15, MPV 0.35.1, jq 1.6, socat 1.7.4, Mosquitto clients 2.0.11, util-linux 2.38.1

## Checks completed before 2026-12-21

- Bash syntax check passed for all six staged scripts.
- Station file contains seven complete records with unique IDs.
- Isolated MPV IPC smoke test passed using a temporary socket and the null audio output.
- A two-second generated tone played through the ALSA device selected by the installed script; MPV exited successfully. Physical audibility was not independently confirmed at that time.

## Additional runtime smoke — 2026-12-13

- Fresh start initially returned 1 after launching MPV. Trace showed `get_current_station` returning failure when the saved-station file was absent; `common.sh` uses `set -e`.
- Staging-only fix: an absent saved-station file now produces an empty value with successful status. `bash -n` passed afterward.
- Repeated with dummy, local-only configs and a stub publisher: `start`=0, `status`=RUNNING, `state-json`=0 with valid JSON, `stop`=0. Temporary state and dummy configs were removed.
- Re-ran `common.sh --selftest` with dummy local-only configs after the fix: PASSED.
- `mpv_watch.sh` inspection found it polls state and publishes changes; it does not load stations. The reported double-load behavior was not reproduced in that test.

## Manual MQTT and device verification — 2026-12-21

- Used a dedicated MQTT test account; authentication and subscription to a test topic succeeded.
- Published and read a unique test message on `radio-suite/test/probe`; the retained test message was then removed successfully.
- The user confirmed that radio playback worked directly on the plate1 device.
- The supplied Home Assistant screenshot shows the radio status as `playing`, station `TOK FM`, and volume 77.

## Scope and remaining limits

- The `bin/mqtt_discovery.sh` script was inspected but not run. It publishes retained discovery configuration using fixed `homeassistant/...` topics, `radio_*` unique IDs, and the device identifier `ha_radio`; running it could overwrite or alter production Home Assistant entities.
- The screenshot confirms that Home Assistant displays the existing radio entities and live playback state. It does not by itself verify every HA control action or a fresh discovery creation and cleanup cycle.
- A complete isolated end-to-end Home Assistant Discovery test remains unperformed.
