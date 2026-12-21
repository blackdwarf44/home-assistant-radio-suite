#!/usr/bin/env bash

BASE_DIR="/home/ha/radio"
MPV="$BASE_DIR/bin/mpv.sh"

last_json=""

while true; do

    json=$("$MPV" state-json)

    if [[ "$json" != "$last_json" ]]; then
        "$MPV" mqtt-state
        last_json="$json"
    fi

    sleep 1
done
