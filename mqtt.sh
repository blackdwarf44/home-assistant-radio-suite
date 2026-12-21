#!/usr/bin/env bash

set -euo pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="$BASE_DIR/config/radio.conf"
MPV="$BASE_DIR/bin/mpv.sh"

source "$CONFIG"

mosquitto_sub \
    -h "$MQTT_HOST" \
    -p "$MQTT_PORT" \
    ${MQTT_USER:+-u "$MQTT_USER"} \
    ${MQTT_PASSWORD:+-P "$MQTT_PASSWORD"} \
    -v \
    -t "${MQTT_TOPIC}/cmd" \
    -t "${MQTT_TOPIC}/cmd/volume" \
    -t "${MQTT_TOPIC}/cmd/station" |
while read -r topic payload
do

    case "$topic" in

        "${MQTT_TOPIC}/cmd")

            case "$payload" in

                start)   "$MPV" start ;;
                stop)    "$MPV" stop ;;
                pause)   "$MPV" pause ;;
                resume)  "$MPV" resume ;;
                mute)    "$MPV" mute ;;
                unmute)  "$MPV" unmute ;;
                next)    "$MPV" next ;;
                prev)    "$MPV" prev ;;
		volume-up)    "$MPV" volume-up ;;
		volume-down)  "$MPV" volume-down ;;

                *)
                    echo "Unknown command: $payload"
                ;;

            esac
        ;;

        "${MQTT_TOPIC}/cmd/station")

    	    station_id=$(
                awk -F'|' -v name="$payload" '
                    $2 == name { print $1; exit }
            ' "$BASE_DIR/config/stations.conf"
        )

        if [ -n "$station_id" ]; then
            "$MPV" load_station "$station_id"
        else
            echo "Unknown station: $payload"
        fi

	;;

        "${MQTT_TOPIC}/cmd/volume")

            if [[ "$payload" =~ ^[0-9]+$ ]]; then
                "$MPV" set-volume "$payload"
            else
                echo "Invalid volume: $payload"
            fi
	;;

    esac

done
