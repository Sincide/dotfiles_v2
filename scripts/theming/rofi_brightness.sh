#!/bin/bash
# Rofi Brightness Control
# Safe brightness control using Rofi for selection

set -euo pipefail

readonly SCRIPT_NAME="rofi_brightness"
readonly CACHE_FILE="/tmp/brightness_cache"
readonly DDCUTIL_TIMEOUT=5

# Safety function for ddcutil
safe_ddcutil() {
    timeout "$DDCUTIL_TIMEOUT" ddcutil "$@" 2>/dev/null || return 1
}

# Get current brightness from first display
get_current_brightness() {
    if [[ -f "$CACHE_FILE" ]]; then
        cat "$CACHE_FILE"
    else
        local brightness
        if brightness=$(safe_ddcutil getvcp 10 --display 1 | grep -o "current value = *[0-9]*" | grep -o "[0-9]*"); then
            echo "$brightness" > "$CACHE_FILE"
            echo "$brightness"
        else
            echo "50"
        fi
    fi
}

# Set brightness on all displays
set_brightness() {
    local brightness=$1
    
    # Clamp values
    [[ $brightness -lt 1 ]] && brightness=1
    [[ $brightness -gt 100 ]] && brightness=100
    
    # Show progress notification
    notify-send "🔄 Setting Brightness" "Adjusting to ${brightness}%..." -t 2000 -h string:x-canonical-private-synchronous:brightness
    
    # Set on all displays sequentially
    for display in 1 2 3; do
        safe_ddcutil setvcp 10 "$brightness" --display "$display" || true
        sleep 0.2
    done
    
    # Update cache and show completion
    echo "$brightness" > "$CACHE_FILE"
    notify-send "💡 Brightness Set" "All displays: ${brightness}%" -t 1500 -h string:x-canonical-private-synchronous:brightness
}

# Show Rofi brightness menu
show_brightness_menu() {
    local current_brightness
    current_brightness=$(get_current_brightness)
    
    # Create brightness options with current marked
    local options=""
    for i in 10 20 30 40 50 60 70 80 90 100; do
        if [[ $i -eq $current_brightness ]]; then
            options+="💡 ${i}% (current)\n"
        else
            options+="🔆 ${i}%\n"
        fi
    done
    
    # Show Rofi menu
    local selected
    selected=$(echo -e "$options" | rofi -dmenu -i -p "💡 Brightness Control" \
        -theme ~/.config/rofi/config.rasi \
        -format "s" \
        -me-select-entry '' \
        -me-accept-entry 'MousePrimary')
    
    if [[ -n "$selected" ]]; then
        # Extract percentage from selection
        local brightness
        brightness=$(echo "$selected" | grep -o "[0-9]*" | head -1)
        
        if [[ -n "$brightness" ]]; then
            set_brightness "$brightness"
        fi
    fi
}

# Main execution
case "${1:-}" in
    "menu")
        show_brightness_menu
        ;;
    "get")
        get_current_brightness
        ;;
    "set")
        if [[ -n "${2:-}" ]]; then
            set_brightness "$2"
        else
            echo "Usage: $0 set <brightness>"
            exit 1
        fi
        ;;
    *)
        echo "Usage: $0 {menu|get|set <value>}"
        exit 1
        ;;
esac