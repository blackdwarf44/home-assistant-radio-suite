#!/bin/bash
#====================================================
# Home Assistant Radio Suite
# mpv.sh v1.3.0
#====================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Wczytanie wspólnych funkcji
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh" || {
    echo "ERROR: cannot load common.sh"
    exit 1
}

load_config

CURRENT_STATION_FILE="$STATE_DIR/current_station"
STATIONS_FILE="$CONFIG_DIR/stations.conf"
CURRENT_VOLUME_FILE="$STATE_DIR/current_volume"

MPV_BIN="$(command -v mpv)"

require() {
    [ -n "$MPV_BIN" ] || fatal "mpv not installed"
}

mkdir -p "$STATE_DIR" "$LOG_DIR"

PIDFILE="$STATE_DIR/mpv.pid"
SOCKET="$MPV_SOCKET"
start() {
    require

    if status >/dev/null 2>&1; then
        echo "Already running"
        return 0
    fi

    rm -f "$SOCKET"

    nohup "$MPV_BIN" \
      --idle=yes \
        --audio-device=alsa/plughw:CARD=C01,DEV=0 \
      --no-video \
      --input-ipc-server="$SOCKET" \
      >>"$LOG_DIR/mpv.log" 2>&1 &

    echo $! > "$PIDFILE"

    # Poczekaj na utworzenie socketu IPC
    wait_socket

    # Przywróć ostatnią stację
    local station
    station="$(get_current_station)"

    if [[ -n "$station" ]]; then
        load_station "$station"

	sleep 0.2

	local volume
	volume="$(get_current_volume)"

	set_property volume "$volume"
    fi


    update_state

    echo "MPV started"
}
stop() {

    if [ -f "$PIDFILE" ]; then
        kill "$(cat "$PIDFILE")" 2>/dev/null || true
        rm -f "$PIDFILE"
    fi

    rm -f "$SOCKET"

    update_state

    echo "MPV stopped"
}

status() {

    if [ ! -f "$PIDFILE" ]; then
        echo "STOPPED"
        return 1
    fi

    local pid
    pid=$(cat "$PIDFILE")

    if kill -0 "$pid" 2>/dev/null; then
        echo "RUNNING"
        return 0
    fi

    rm -f "$PIDFILE"
    rm -f "$SOCKET"

    echo "STOPPED"
    return 1
}

selftest(){
    echo "=== MPV SELFTEST ==="
    echo -n "Binary........ "
    command -v mpv >/dev/null && echo OK || echo FAIL
    echo -n "Socket........ "
    [ -S "$SOCKET" ] && echo OK || echo MISSING
    echo -n "Status........ "
    status
}

wait_socket() {
    local timeout=50

    while [ $timeout -gt 0 ]; do
        [ -S "$SOCKET" ] && return 0
        sleep 0.1
        timeout=$((timeout-1))
    done

    return 1
}

send_ipc() {
    local json="$1"

    require

    if ! wait_socket; then
        echo "ERROR: MPV socket not available"
        return 1
    fi

    printf '%s\n' "$json" | socat - UNIX-CONNECT:"$SOCKET"
}

mqtt_publish() {

    local topic="$1"
    local payload="$2"

    local cmd=(
        mosquitto_pub
        -h "$MQTT_HOST"
        -p "$MQTT_PORT"
        -t "${MQTT_TOPIC}/${topic}"
        -m "$payload"
        -r
    )

    [[ -n "$MQTT_USER" ]] && cmd+=(-u "$MQTT_USER")
    [[ -n "$MQTT_PASSWORD" ]] && cmd+=(-P "$MQTT_PASSWORD")

    "${cmd[@]}"
}

get_property() {
    local property="$1"

    send_ipc "{\"command\":[\"get_property\",\"$property\"]}" \
        | jq -r '.data'
}

set_property() {
    local property="$1"
    local value="$2"

    send_ipc "{\"command\":[\"set_property\",\"$property\",$value]}" >/dev/null
}

load_station() {

    local station="$1"

    [ -z "$station" ] && {
        echo "Usage: load_station <station_id>"
        return 1
    }

    local url

    url=$(awk -F'|' -v id="$station" '
        $1==id {print $3}
    ' "$CONFIG_DIR/stations.conf")

    if [ -z "$url" ]; then
        echo "Station not found: $station"
        return 1
    fi

    if send_ipc "{\"command\":[\"loadfile\",\"$url\",\"replace\"]}" >/dev/null; then
    	save_current_station "$station"
    fi
}

load_station_list() {
    STATION_IDS=()

    while IFS='|' read -r id name url || [ -n "$id" ]; do
        [[ -z "$id" || "$id" =~ ^# ]] && continue
        STATION_IDS+=("$id")
    done < "$STATIONS_FILE"
}

find_station_index() {
    local target="$1"

    for i in "${!STATION_IDS[@]}"; do
        if [[ "${STATION_IDS[$i]}" == "$target" ]]; then
            echo "$i"
            return 0
        fi
    done

    return 1
}

next_station() {
    load_station_list

    local current
    current=$(get_current_station)

    local idx
    idx=$(find_station_index "$current") || return 1

    idx=$((idx + 1))

    if (( idx >= ${#STATION_IDS[@]} )); then
        idx=0
    fi

    load_station "${STATION_IDS[$idx]}"
}

prev_station() {
    load_station_list

    local current
    current=$(get_current_station)

    local idx
    idx=$(find_station_index "$current") || return 1

    idx=$((idx - 1))

    if (( idx < 0 )); then
        idx=$((${#STATION_IDS[@]} - 1))
    fi

    load_station "${STATION_IDS[$idx]}"
}

save_current_station() {
    echo "$1" > "$CURRENT_STATION_FILE"
}

get_current_station() {
    if [[ -f "$CURRENT_STATION_FILE" ]]; then
        cat "$CURRENT_STATION_FILE"
    fi
}
# get-title(){ echo ""; }
# get-url(){ echo ""; }

save_current_volume() {
    echo "$1" > "$CURRENT_VOLUME_FILE"
}

get_current_volume() {
    [ -f "$CURRENT_VOLUME_FILE" ] \
        && cat "$CURRENT_VOLUME_FILE" \
        || echo "100"
}

get-title() {
    status >/dev/null 2>&1 || {
        echo ""
        return 1
    }

    local metadata artist title icy media

    metadata=$(get_property filtered-metadata 2>/dev/null)

    artist=$(echo "$metadata" | jq -r '.Artist // empty')
    title=$(echo "$metadata" | jq -r '.Title // empty')
    icy=$(echo "$metadata" | jq -r '."icy-title" // empty')

    if [[ -n "$artist" && -n "$title" ]]; then
        echo "$artist - $title"
        return
    fi

    if [[ -n "$icy" ]]; then
        echo "$icy"
        return
    fi

    if [[ -n "$title" ]]; then
        echo "$title"
        return
    fi

    media=$(get_property media-title 2>/dev/null)

    if [[ -n "$media" && "$media" != "null" ]]; then
        if [[ "$media" =~ \.(mp3|aac|ogg|opus)$ ]]; then
            get_station_name
        else
            echo "$media"
        fi
    else
        get_station_name
    fi
}

get_station_name() {

    local id
    id=$(get_current_station)

    awk -F'|' -v station="$id" '
        $1 == station { print $2 }
    ' "$STATIONS_FILE"
}
get-url() {
    status >/dev/null 2>&1 || {
    echo "MPV is not running"
    return 1
    }

    get_property path
}
info() {
    cat <<EOF
Status  : $(get-status)
Station : $(get_current_station)
Title   : $(get-title)
URL     : $(get-url)
Volume  : $(get-volume)
Muted   : $(get-mute-state)
Paused  : $(get-pause-state)
EOF
}
get-status() {
    if ! status >/dev/null 2>&1; then
        echo "stopped"
        return
    fi

    if [[ "$(get-pause-state)" == "true" ]]; then
        echo "paused"
    else
        echo "playing"
    fi
}
get-volume() {
    status >/dev/null 2>&1 || {
    echo "MPV is not running"
    return 1
    }

    get_property volume
}
get-mute-state() {
    get_property mute
}
get-pause-state() {
    get_property pause
}
set-volume() {
    status >/dev/null 2>&1 || {
    echo "MPV is not running"
    return 1
    }

    local volume="$1"
    [[ -z "$volume" ]] && {
    echo "Usage: set-volume <0-100>"
    return 1
    }
    
    (( volume < 0 )) && volume=0
    (( volume > 100 )) && volume=100

    set_property volume "$volume" >/dev/null
    save_current_volume "$volume"

    update_state
}
volume-up() {
    status >/dev/null 2>&1 || {
    echo "MPV is not running"
    return 1
    }

    local step="${1:-5}"
    local current

    current=$(get_property volume)
    current=$(printf "%.0f" "$current")

    local new=$((current + step))

    (( new > 100 )) && new=100
    
    set_property volume "$new" >/dev/null
    save_current_volume "$new"

    update_state
}
volume-down() {
    status >/dev/null 2>&1 || {
    echo "MPV is not running"
    return 1
    }
 
    local step="${1:-5}"
    local current

    current=$(get_property volume)
    current=$(printf "%.0f" "$current")

    local new=$((current - step))

    (( new < 0 )) && new=0

    set_property volume "$new" >/dev/null
    save_current_volume "$new"

    update_state
}
pause() {

    status >/dev/null 2>&1 || {
        echo "MPV is not running"
        return 1
    }

    set_property pause true
    update_state
}

resume() {

    status >/dev/null 2>&1 || {
        echo "MPV is not running"
        return 1
    }

    set_property pause false
    update_state
}

mute() {

    status >/dev/null 2>&1 || {
        echo "MPV is not running"
        return 1
    }

    set_property mute true
    update_state
}

unmute() {

    status >/dev/null 2>&1 || {
        echo "MPV is not running"
        return 1
    }

    set_property mute false
    update_state
}
quit() {
    send_ipc '{"command":["quit"]}'
}
mqtt-test() {
    mqtt_publish "test" "Hello MQTT"
}
update_state() {
    mqtt_publish_state
}
build_state_json() {

    if ! status >/dev/null 2>&1; then
        jq -n \
            --arg station "$(get_current_station)" \
            '{
                status: "stopped",
                station: $station,
                title: "",
                url: "",
                volume: 0,
                muted: false,
                paused: false
            }'
        return
    fi

    jq -n \
        --arg status "$(get-status)" \
        --arg station "$(get_station_name)" \
        --arg title "$(get-title)" \
        --arg url "$(get-url)" \
        --argjson volume "$(printf "%.0f" "$(get-volume)")" \
        --argjson muted "$(get-mute-state)" \
        --argjson paused "$(get-pause-state)" \
        '{
            status: $status,
            station: $station,
            title: $title,
            url: $url,
            volume: $volume,
            muted: $muted,
            paused: $paused
        }'
}
mqtt_publish_state() {
    mqtt_publish "state" "$(build_state_json)"
}

case "${1:-}" in
start) start;;
stop) stop;;
status) status;;
info) info;;
selftest) selftest;;
load_station|load-station) shift; load_station "$@";;
current_station) get_current_station;;
station_name) get_station_name;;
get-title) get-title;;
get-url) get-url;;
get-volume) get-volume;;
get-mute-state) get-mute-state;;
get-pause-state) get-pause-state;;
set-volume) shift; set-volume "$1";;
volume-up) shift; volume-up "${1:-}";;
volume-down) shift; volume-down "${1:-}";;
pause) pause;;
resume) resume;;
mute) mute;;
unmute) unmute;;
next) next_station;;
prev) prev_station;;
mqtt-test) mqtt-test;;
state-json) build_state_json;;
mqtt-state) mqtt_publish_state;;
quit) quit;;
*) echo "Usage: mpv.sh <command>"; exit 1;;
esac
