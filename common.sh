#!/usr/bin/env bash
# =============================================================================
# Radio Suite v1.3.0
# common.sh
# Common library used by all Radio Suite scripts.
# =============================================================================

set -Eeuo pipefail

readonly RADIO_VERSION="1.3.0"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RADIO_HOME="${RADIO_HOME:-$(cd "$SCRIPT_DIR/.." && pwd)}"

CONFIG_DIR="$RADIO_HOME/config"
RUN_DIR="$RADIO_HOME/run"
LOG_DIR="$RADIO_HOME/logs"
STATE_DIR="$RADIO_HOME/state"

RADIO_CONF="$CONFIG_DIR/radio.conf"
MQTT_CONF="$CONFIG_DIR/mqtt.conf"
STATIONS_CONF="$CONFIG_DIR/stations.conf"

mkdir -p "$RUN_DIR" "$LOG_DIR" "$STATE_DIR"

timestamp() {
    date '+%Y-%m-%d %H:%M:%S'
}

log() {
    local level="$1"; shift
    printf '[%s] %-5s %s\n' "$(timestamp)" "$level" "$*" | tee -a "$LOG_DIR/radio.log"
}

info()  { log INFO "$@"; }
warn()  { log WARN "$@"; }
error() { log ERROR "$@"; }

fatal() {
    error "$@"
    exit 1
}

require_command() {
    command -v "$1" >/dev/null 2>&1 || fatal "Missing dependency: $1"
}

check_dependencies() {
    require_command mpv
    require_command jq
    require_command socat
}

load_config() {
    [[ -f "$RADIO_CONF" ]] || fatal "Missing $RADIO_CONF"
    # shellcheck disable=SC1090
    source "$RADIO_CONF"

    [[ -f "$MQTT_CONF" ]] && source "$MQTT_CONF"
}

lock() {
    exec 9>"$RUN_DIR/radio.lock"
    flock -n 9 || fatal "Another Radio Suite process is already running."
}

unlock() {
    flock -u 9 || true
}

version() {
    echo "$RADIO_VERSION"
}

selftest() {
    info "Running self-test..."
    check_dependencies
    load_config
    [[ -f "$STATIONS_CONF" ]] || fatal "Missing stations.conf"
    info "Configuration OK"
    info "Dependencies OK"
    info "Self-test PASSED"
}

if [[ "${1:-}" == "--selftest" ]]; then
    selftest
fi
