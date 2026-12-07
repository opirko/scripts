#!/bin/bash
# Monitors CPU and AMD GPU utilization and temperature in real-time.

INTERVAL=5
LIMIT=0

show_help() {
    echo "Usage: $0 [OPTIONS]"
    echo "Options:"
    echo "  -i, --dump-interval N    Number of seconds between dumps (default 5)"
    echo "  -l, --limit N            Quit after dumping N lines, default forever"
    echo "  -h, --help               Show this help message"
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -i|--dump-interval)
            if [[ -z "${2:-}" ]] || ! [[ "$2" =~ ^[0-9]+$ ]] || [ "$2" -le 0 ]; then
                echo "Error: Interval must be a positive integer"
                exit 1
            fi
            INTERVAL="$2"
            shift 2
            ;;
        -l|--limit)
            if [[ -z "${2:-}" ]] || ! [[ "$2" =~ ^[0-9]+$ ]] || [ "$2" -le 0 ]; then
                echo "Error: Limit must be a positive integer"
                exit 1
            fi
            LIMIT="$2"
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

if ! command -v sensors &> /dev/null; then
    echo "Error: 'sensors' is not installed. Please install it (e.g., sudo apt install lm-sensors) and try again."
    exit 1
fi

find_amd_gpu_paths() {
    GPU_BUSY_PATH=""
    GPU_TEMP_PATH=""

    for card_dev in /sys/class/drm/card*/device; do
        [ -d "$card_dev" ] || continue
        driver_name=$(basename "$(readlink -f "$card_dev/driver" 2>/dev/null)" 2>/dev/null)
        if [ "$driver_name" = "amdgpu" ]; then
            if [ -r "$card_dev/gpu_busy_percent" ]; then
                GPU_BUSY_PATH="$card_dev/gpu_busy_percent"
            fi
            for hwmon_dir in "$card_dev"/hwmon/hwmon*; do
                if [ -r "$hwmon_dir/temp1_input" ]; then
                    GPU_TEMP_PATH="$hwmon_dir/temp1_input"
                    break
                fi
            done
            break
        fi
    done
}

get_gpu_stats() {
    if [ -n "$GPU_BUSY_PATH" ] && [ -r "$GPU_BUSY_PATH" ]; then
        gpu_util="$(cat "$GPU_BUSY_PATH")%"
    else
        gpu_util="N/A"
    fi

    if [ -n "$GPU_TEMP_PATH" ] && [ -r "$GPU_TEMP_PATH" ]; then
        raw_temp=$(cat "$GPU_TEMP_PATH")
        gpu_temp=$(awk "BEGIN { printf \"+%.1f°C\", $raw_temp / 1000 }")
    else
        gpu_temp="N/A"
    fi
}

find_amd_gpu_paths

COUNT=0
while true; do
    cpu_util=$(awk '{u=$2+$4; t=$2+$4+$5; if (NR==1){u1=u; t1=t;} else printf "%.1f%%", ($2+$4-u1) * 100 / (t-t1); }' \
        <(grep 'cpu ' /proc/stat) \
        <(sleep "$INTERVAL"; grep 'cpu ' /proc/stat))

    cpu_temp=$(sensors | awk '/Tctl:/ {print $2; exit}')
    [ -z "$cpu_temp" ] && cpu_temp="N/A"

    get_gpu_stats

    echo "$(date '+%Y-%m-%d %H:%M:%S'): CPU = $cpu_util ($cpu_temp) | AMD GPU = $gpu_util ($gpu_temp)"

    COUNT=$((COUNT + 1))
    if [ "$LIMIT" -gt 0 ] && [ "$COUNT" -ge "$LIMIT" ]; then
        break
    fi
done
