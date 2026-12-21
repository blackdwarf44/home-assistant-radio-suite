#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG="$BASE_DIR/config/radio.conf"

source "$CONFIG"

publish() {

    local topic="$1"
    local payload="$2"

    mosquitto_pub \
        -h "$MQTT_HOST" \
        -p "$MQTT_PORT" \
        -u "$MQTT_USER" \
        -P "$MQTT_PASSWORD" \
        -r \
        -t "$topic" \
        -m "$payload"
}
device() {

cat <<EOF
{
  "identifiers":["ha_radio"],
  "name":"Home Assistant Radio Suite",
  "manufacturer":"Black Ash",
  "model":"MPV Radio Suite"
}
EOF

}
publish_sensor() {

    local id="$1"
    local name="$2"
    local value="$3"

    publish \
        "homeassistant/sensor/radio/${id}/config" \
"$(cat <<EOF
{
  "name":"${name}",
  "unique_id":"radio_${id}",
  "state_topic":"radio/state",
  "value_template":"${value}",
  "device":$(device)
}
EOF
)"

}

publish_button() {

    local id="$1"
    local name="$2"
    local command="$3"

    publish \
        "homeassistant/button/radio/${id}/config" \
"$(cat <<EOF
{
  "name":"${name}",
  "unique_id":"radio_${id}",
  "command_topic":"radio/cmd",
  "payload_press":"${command}",
  "device":$(device)
}
EOF
)"

}
build_station_options() {

    local first=1

    echo "["

    while IFS='|' read -r id name url || [ -n "$id" ]; do

        [[ -z "$id" || "$id" =~ ^# ]] && continue

        if [[ $first -eq 0 ]]; then
            echo ","
        fi

        printf '  "%s"' "$name"

        first=0

    done < "$BASE_DIR/config/stations.conf"

    echo
    echo "]"

}
publish_select() {

    local id="$1"
    local name="$2"
    local state_topic="$3"
    local command_topic="$4"
    local options="$5"
    local value_template="$6"

    publish \
        "homeassistant/select/radio/${id}/config" \
"$(cat <<EOF
{
  "name":"${name}",
  "unique_id":"radio_${id}",
  "state_topic":"${state_topic}",
  "value_template":"${value_template}",
  "command_topic":"${command_topic}",
  "options":${options},
  "device":$(device)
}
EOF
)"

}
publish_number() {

    local id="$1"
    local name="$2"
    local command_topic="$3"
    local value_template="$4"
    local min="$5"
    local max="$6"
    local step="$7"

    publish \
        "homeassistant/number/radio/${id}/config" \
"$(cat <<EOF
{
  "name":"${name}",
  "unique_id":"radio_${id}",
  "command_topic":"${command_topic}",
  "state_topic":"radio/state",
  "value_template":"${value_template}",
  "command_template":"{{ value | int }}",
  "min":${min},
  "max":${max},
  "step":${step},
  "mode":"slider",
  "device":$(device)
}
EOF
)"

}

publish_switch() {

    local id="$1"
    local name="$2"
    local command_topic="$3"
    local value_template="$4"
    local payload_on="$5"
    local payload_off="$6"

    publish \
        "homeassistant/switch/radio/${id}/config" \
"$(cat <<EOF
{
  "name":"${name}",
  "unique_id":"radio_${id}",
  "state_topic":"radio/state",
  "value_template":"${value_template}",
  "command_topic":"${command_topic}",
  "payload_on":"${payload_on}",
  "payload_off":"${payload_off}",
  "state_on":"true",
  "state_off":"false",
  "device":$(device)
}
EOF
)"
}

#################################
#       BUTTONS & SENSORS       #
#################################

publish_sensor \
    status \
    "Radio Status" \
    "{{ value_json.status }}"

publish_sensor \
    station \
    "Radio Station" \
    "{{ value_json.station }}"

publish_sensor \
    title \
    "Radio Title" \
    "{{ value_json.title }}"

publish_button \
    start \
    "Radio Start" \
    start
publish_button \
    stop \
    "Radio Stop" \
    stop

publish_button \
    next \
    "Radio Next" \
    next

publish_button \
    prev \
    "Radio Previous" \
    prev

#publish_button \
#    mute \
#    "Mute" \
#    mute

#publish_button \
#    unmute \
#    "Radio Unmute" \
#    unmute

publish_switch \
    mute \
    "Radio Mute" \
    "radio/cmd" \
    "{{ value_json.muted }}" \
    "mute" \
    "unmute"

publish_button \
    volume_up \
    "Volume +" \
    volume-up

publish_button \
    volume_down \
    "Volume -" \
    volume-down

publish_button \
    pause \
    "Radio Pause" \
    pause

publish_button \
    resume \
    "Radio Resume" \
    resume

publish_select \
    station_select \
    "Radio Station Select" \
    "radio/state" \
    "radio/cmd/station" \
    "$(build_station_options)" \
    "{{ value_json.station }}"

publish_number \
    volume \
    "Radio Volume" \
    "radio/cmd/volume" \
    "{{ value_json.volume }}" \
    0 \
    100 \
    1
echo
echo "MQTT Discovery published successfully."
