#!/bin/bash
# Simple Brightness Display for Waybar
# Just shows current brightness, no controls

set -euo pipefail

readonly CACHE_FILE="/tmp/brightness_cache"
readonly CACHE_TIMEOUT=60  # Only update every 60 seconds to reduce ddcutil calls

# Icons for brightness levels
get_brightness_icon() {
    local brightness=$1
    if [[ $brightness -ge 80 ]]; then
        echo "☀️"
    elif [[ $brightness -ge 60 ]]; then
        echo "🔆"
    elif [[ $brightness -ge 40 ]]; then
        echo "🔅"
    elif [[ $brightness -ge 20 ]]; then
        echo "🌤️"
    else
        echo "🌙"
    fi
}

# Get brightness (cached to avoid frequent ddcutil calls)
get_brightness() {
    # Check cache first
    if [[ -f "$CACHE_FILE" ]]; then
        local cache_timestamp
        cache_timestamp=$(stat -c %Y "$CACHE_FILE" 2>/dev/null || echo 0)
        local current_time=$(date +%s)
        local cache_age=$((current_time - cache_timestamp))
        if [[ $cache_age -lt $CACHE_TIMEOUT ]]; then
            cat "$CACHE_FILE"
            return 0
        fi
    fi
    
    # Try to get fresh value with shorter timeout and error handling
    local brightness
    if brightness=$(timeout 2s ddcutil getvcp 10 --display 1 --sleep-multiplier 0.1 2>/dev/null | grep -o "current value = *[0-9]*" | grep -o "[0-9]*"); then
        echo "$brightness" > "$CACHE_FILE"
        echo "$brightness"
    else
        # Use cached value or default
        if [[ -f "$CACHE_FILE" ]]; then
            cat "$CACHE_FILE"
        else
            echo "50"
        fi
    fi
}

# Output for Waybar
brightness=$(get_brightness)
icon=$(get_brightness_icon "$brightness")

echo "{\"text\":\"$icon $brightness%\", \"tooltip\":\"Brightness: $brightness%\\nClick to open brightness menu\", \"percentage\":$brightness, \"class\":\"brightness\"}"