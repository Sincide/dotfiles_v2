#!/usr/bin/env bash

# Rofi Brightness Control Script - Desktop Only Version
# Controls external monitors using ddcutil (no laptop display support)

# Global settings
LOCK_DIR="/tmp/brightness-control"
CACHE_FILE="$LOCK_DIR/brightness_cache"
CACHE_DURATION=10  # Cache for 10 seconds
DDCUTIL_TIMEOUT=3  # 3 second timeout for ddcutil commands

# Ensure lock directory exists
mkdir -p "$LOCK_DIR"

# Function to run ddcutil with timeout and proper error handling
run_ddcutil_safe() {
    local cmd="$1"
    local lockfile="$LOCK_DIR/ddcutil.lock"
    
    # Try to acquire lock with timeout
    if ! (
        exec 200>"$lockfile"
        if ! flock -n 200; then
            # If we can't get the lock immediately, just return cached value or default
            return 1
        fi
        
        # Run ddcutil with timeout
        timeout "$DDCUTIL_TIMEOUT" $cmd 2>/dev/null
    ); then
        return 1
    fi
    
    return 0
}

# Function to get current brightness percentage (external monitors only)
get_current_brightness() {
    # Check cache first
    if [[ -f "$CACHE_FILE" ]]; then
        local cache_age=$(( $(date +%s) - $(stat -c %Y "$CACHE_FILE" 2>/dev/null || echo 0) ))
        if [[ $cache_age -lt $CACHE_DURATION ]]; then
            local cached_brightness=$(cat "$CACHE_FILE" 2>/dev/null)
            if [[ -n "$cached_brightness" && "$cached_brightness" -ge 0 && "$cached_brightness" -le 100 ]]; then
                echo "$cached_brightness"
                return
            fi
        fi
    fi
    
    if command -v ddcutil &> /dev/null; then
        # Try to get brightness from first available external monitor with safety
        local external_brightness=$(run_ddcutil_safe "ddcutil getvcp 10" | grep -oP 'current value =\s*\K\d+' | head -n1)
        if [[ -n "$external_brightness" && "$external_brightness" -ge 0 && "$external_brightness" -le 100 ]]; then
            # Cache the result
            echo "$external_brightness" > "$CACHE_FILE"
            echo "$external_brightness"
            return
        fi
    fi
    
    # Default fallback for external monitors - also cache this
    echo "50" > "$CACHE_FILE"
    echo "50"
}

# Function to set brightness for all external monitors
set_brightness() {
    local brightness_percent="$1"
    local success=false
    
    echo "🔆 Setting external monitor brightness to ${brightness_percent}%..."
    
    # Set external monitor brightness using ddcutil with safety
    if command -v ddcutil &> /dev/null; then
        # Try to set brightness on all available external monitors
        # Use ddcutil detect to find monitors, but fallback to trying common display numbers
        local displays=$(run_ddcutil_safe "ddcutil detect --brief" | grep -oP 'Display \K\d+')
        
        if [[ -n "$displays" ]]; then
            while IFS= read -r display_num; do
                if run_ddcutil_safe "ddcutil setvcp --display=$display_num 10 $brightness_percent"; then
                    echo "  ✓ External monitor $display_num: ${brightness_percent}%"
                    success=true
                else
                    echo "  ⚠ Failed to set brightness for monitor $display_num"
                fi
            done <<< "$displays"
        else
            # Fallback: try common display numbers without detection
            echo "  ⚡ No displays detected, trying fallback method..."
            for display_num in 1 2 3; do
                if run_ddcutil_safe "ddcutil setvcp --display=$display_num 10 $brightness_percent"; then
                    echo "  ✓ External monitor $display_num: ${brightness_percent}%"
                    success=true
                fi
            done
        fi
    else
        echo "  ⚠ ddcutil not available"
    fi
    
    if $success; then
        # Update cache with new brightness value
        echo "$brightness_percent" > "$CACHE_FILE"
        notify-send "🔆 Evil Space Brightness" "Set external monitors to ${brightness_percent}%" -i display-brightness
    else
        notify-send "⚠️ Evil Space Brightness" "Failed to adjust brightness - check i2c permissions or ddcutil setup" -i dialog-error
    fi
}

# Function to show rofi brightness selector
show_brightness_selector() {
    local current_brightness=$(get_current_brightness)
    
    # Create brightness options with current selection marked
    local options=""
    for level in 10 25 50 75 100; do
        if [[ "$level" == "$current_brightness" ]] || [[ "$level" -eq "$current_brightness" ]]; then
            options+="🔆 ${level}% (current)\n"
        else
            options+="   ${level}%\n"
        fi
    done
    
    # Show rofi selector positioned in top-right
    local selected=$(echo -e "$options" | rofi -dmenu -i -p "🔆 Monitor Brightness:" -format "s" \
        -theme-str 'window { location: northeast; anchor: northeast; x-offset: -20px; y-offset: 50px; width: 300px; }' \
        -theme-str 'listview { lines: 5; }' \
        -theme-str 'element { padding: 8px; }' \
        -theme-str 'element selected { background-color: rgba(173, 198, 255, 0.3); }')
    
    if [[ -n "$selected" ]]; then
        # Extract brightness percentage from selection
        local brightness_value=$(echo "$selected" | grep -oP '\d+(?=%)')
        if [[ -n "$brightness_value" ]]; then
            set_brightness "$brightness_value"
        fi
    fi
}

# Function to get brightness status for waybar
get_brightness_status() {
    local brightness=$(get_current_brightness)
    
    # Choose icon based on brightness level
    local icon=""
    if [[ "$brightness" -le 20 ]]; then
        icon="🌑"
    elif [[ "$brightness" -le 40 ]]; then
        icon="🌘"
    elif [[ "$brightness" -le 60 ]]; then
        icon="🌗"
    elif [[ "$brightness" -le 80 ]]; then
        icon="🌖"
    else
        icon="🌕"
    fi
    
    echo "$icon ${brightness}%"
}

# Main logic
case "$1" in
    "selector")
        show_brightness_selector
        ;;
    "set")
        if [[ -n "$2" ]] && [[ "$2" =~ ^[0-9]+$ ]] && [[ "$2" -ge 1 ]] && [[ "$2" -le 100 ]]; then
            set_brightness "$2"
        else
            echo "Usage: $0 set <1-100>"
            exit 1
        fi
        ;;
    "status")
        get_brightness_status
        ;;
    "current")
        get_current_brightness
        ;;
    *)
        echo "Usage: $0 {selector|set <percentage>|status|current}"
        echo "  selector - Show rofi brightness selector"
        echo "  set N    - Set brightness to N% (1-100)"
        echo "  status   - Get formatted status for waybar"
        echo "  current  - Get current brightness percentage"
        exit 1
        ;;
esac