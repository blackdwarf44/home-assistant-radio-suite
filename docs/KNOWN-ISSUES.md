# Known issues and release limits

- mpv_watch.sh and backup.sh assume the install path /home/ha/radio.
- backup.sh includes local configuration in generated archives, so those archives may contain MQTT credentials and must remain private.
- No systemd unit or restore procedure is included.
- No automated test suite or ShellCheck installation is included in the snapshot.
- End-to-end MQTT and Home Assistant validation remains pending.

- The integration examples were not present in the Donjon v1.3.0 archive; the review copy carries them forward from v1.2.1 and needs MQTT/HA/OpenHASP compatibility validation.

