# Home Assistant Radio Suite

## v1.3.0

### Added
- MPV watcher service (`mpv_watch.sh`)
- `state-json` command
- MQTT Number entity for volume slider
- Generic `publish_number()` function for MQTT Discovery

### Changed
- Refactored state generation into `build_state_json()`
- MQTT state publishing simplified
- MQTT Discovery refactored for reusable entity publishing

### Fixed
- Automatic metadata refresh after station change
- Eliminated stale song titles
- Improved Radio 357 metadata handling
- Automatic MQTT state synchronization

## v1.2.1

### Added
- VERSION file
- CHANGELOG.md
- README.md
- backup.sh

### Fixed
- stations.conf correctly supports files without trailing newline.
- next/prev station navigation stabilized.

### Notes
- Standardized project structure.
