# v1.3.0 Debian test report

## Environment

- Debian GNU/Linux 12 (Bookworm)
- Bash 5.2.15, MPV 0.35.1, jq 1.6, socat 1.7.4, Mosquitto clients 2.0.11, util-linux 2.38.1

## Checks completed

- Bash syntax check passed for all six staged scripts.
- Station file contains seven complete records with unique IDs.
- Isolated MPV IPC smoke test passed using a temporary socket and the null audio output.
- A two-second generated tone played through the ALSA device selected by the installed script; MPV exited successfully. Physical audibility could not be independently confirmed remotely.

## Not completed

- Full application behavior with a dedicated test configuration.
- MQTT broker publishing/subscription using test-only topics.
- Home Assistant Discovery entity creation and cleanup.

## Additional runtime smoke — 2026-12-13

- Fresh start initially returned 1 after launching MPV. Trace showed `get_current_station` returning failure when the saved-station file was absent; `common.sh` uses `set -e`.
- Staging-only fix: an absent saved-station file now produces an empty value with successful status. `bash -n` passed afterward.
- Repeated with dummy, local-only configs and a stub publisher: `start`=0, `status`=RUNNING, `state-json`=0 with valid JSON, `stop`=0. Temporary state and dummy configs were removed.
- Re-ran `common.sh --selftest` with dummy local-only configs after the fix: PASSED.
- `mpv_watch.sh` inspection found it polls state and publishes changes; it does not load stations. The reported double-load behavior was not reproduced and still needs an end-to-end startup test with a saved station.
- MQTT/Home Assistant end-to-end validation remains pending.
