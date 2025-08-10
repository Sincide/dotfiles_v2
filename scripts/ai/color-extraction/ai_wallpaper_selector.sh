#!/usr/bin/env bash

# AI Wallpaper Selector
# Uses rofi to select wallpaper and applies AI-generated colors
# This is the script called by the Mod+Shift+W keybinding

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
readonly WALLPAPER_DIR="$DOTFILES_DIR/assets/wallpapers"
readonly AI_COLORS_SCRIPT="$DOTFILES_DIR/scripts/ai/color-extraction/claude_colors.py"

# Function to select wallpaper interactively using rofi with cache status
select_wallpaper_with_rofi() {
    # Check for rofi
    if ! command -v rofi >/dev/null 2>&1; then
        echo "❌ Rofi not found. Cannot select wallpaper interactively."
        return 1
    fi
    
    # First, let user select category using rofi
    local categories=$(find "$WALLPAPER_DIR" -mindepth 1 -type d -printf "%f\n" | sort)
    local category=$(echo "$categories" | rofi -dmenu -p "🤖 AI Colors - Select Category:")
    
    if [[ -z "$category" ]]; then
        echo "❌ No category selected"
        return 1
    fi
    
    # Generate wallpaper list with cache status indicators
    local wallpaper_list=""
    while IFS= read -r -d '' wallpaper_file; do
        local wallpaper_name=$(basename "$wallpaper_file")
        local cache_status=$(check_cache_status "$wallpaper_file")
        
        if [[ "$cache_status" == "cached" ]]; then
            wallpaper_list+="⚡ $wallpaper_name (cached)\n"
        else
            wallpaper_list+="🤖 $wallpaper_name\n"
        fi
    done < <(find "$WALLPAPER_DIR/$category" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) -print0 | sort -z)
    
    # Remove trailing newline
    wallpaper_list=$(echo -e "$wallpaper_list" | sed '$d')
    
    # Let user select wallpaper with cache indicators
    local selected_wallpaper=$(echo -e "$wallpaper_list" | rofi -dmenu -p "🎨 AI Colors - Select from $category:")
    
    if [[ -n "$selected_wallpaper" ]]; then
        # Extract the actual filename from the selection (remove cache indicators)
        local clean_name=$(echo "$selected_wallpaper" | sed 's/^[⚡🤖] //' | sed 's/ (cached)$//')
        echo "$WALLPAPER_DIR/$category/$clean_name"
        return 0
    else
        echo "❌ No wallpaper selected"
        return 1
    fi
}

# Function to check if wallpaper is cached
check_cache_status() {
    local wallpaper="$1"
    
    # Use python to check cache status
    python3 -c "
import sys
sys.path.append('$DOTFILES_DIR/scripts/ai/color-extraction/core')
from cache_manager import CacheManager

class MockLogger:
    def debug(self, msg): pass
    def info(self, msg): pass
    def success(self, msg): pass
    def warning(self, msg): pass
    def error(self, msg): pass

cache_manager = CacheManager(MockLogger())
is_cached = cache_manager.is_cached('$wallpaper')
print('cached' if is_cached else 'not_cached')
" 2>/dev/null || echo "not_cached"
}

# Function to apply wallpaper using AI colors with progress notifications
apply_ai_wallpaper() {
    local wallpaper="$1"
    local wallpaper_name="$(basename "$wallpaper")"
    
    echo "🤖 Applying AI-generated colors for: $wallpaper_name"
    
    # Set the wallpaper using swww first
    if command -v swww >/dev/null 2>&1; then
        echo "🖼️ Setting wallpaper..."
        swww img "$wallpaper" --transition-fps 60 --transition-type grow --transition-pos center
    else
        echo "⚠️ swww not found, skipping wallpaper setting"
    fi
    
    # Check if wallpaper is cached for initial notification
    local cache_status=$(check_cache_status "$wallpaper")
    
    if [[ "$cache_status" == "cached" ]]; then
        show_notification "AI Colors" "⚡ Using cached analysis for $wallpaper_name (instant theming!)" "dialog-information"
        echo "⚡ Using cached analysis - instant theming!"
    else
        show_notification "AI Colors" "🤖 Analyzing $wallpaper_name with AI vision..." "dialog-information"
        echo "🔍 Analyzing with Claude Code AI vision (this may take 10-15 seconds)..."
        
        # Start progress notifications in background
        start_progress_notifications "$wallpaper_name" &
        local progress_pid=$!
    fi
    
    # Apply AI colors with force enabled (including dangerous templates for complete theming)
    echo "🎨 Processing AI colors..."
    if [[ -x "$AI_COLORS_SCRIPT" ]]; then
        env CLAUDE_COLORS_FORCE=true CLAUDE_COLORS_FORCE_DANGEROUS=true "$AI_COLORS_SCRIPT" image "$wallpaper" >/dev/null 2>&1
        local ai_exit_code=$?
        
        # Kill progress notifications if they were started
        if [[ -n "${progress_pid:-}" ]]; then
            kill $progress_pid 2>/dev/null || true
            wait $progress_pid 2>/dev/null || true
        fi
        
        if [[ $ai_exit_code -eq 0 ]]; then
            show_notification "AI Colors" "✅ Successfully applied AI colors for $wallpaper_name!" "dialog-information"
            echo "✅ AI theming completed successfully!"
        else
            show_notification "AI Colors" "❌ Failed to apply AI colors for $wallpaper_name" "dialog-error"
            echo "❌ AI theming failed"
        fi
        
        return $ai_exit_code
    else
        echo "❌ AI Colors script not found or not executable: $AI_COLORS_SCRIPT"
        show_notification "AI Colors" "❌ AI Colors script not found" "dialog-error"
        return 1
    fi
}

# Function to send progress notifications every 5 seconds
start_progress_notifications() {
    local wallpaper_name="$1"
    local count=1
    
    while true; do
        sleep 5
        case $((count % 4)) in
            1) show_notification "AI Colors" "🔍 Analyzing image content and mood..." "dialog-information" ;;
            2) show_notification "AI Colors" "🎨 Extracting semantic colors..." "dialog-information" ;;
            3) show_notification "AI Colors" "📐 Generating Material Design palette..." "dialog-information" ;;
            0) show_notification "AI Colors" "📄 Applying colors to configuration..." "dialog-information" ;;
        esac
        ((count++))
    done
}

# Function to show notification
show_notification() {
    local title="$1"
    local message="$2"
    local icon="${3:-dialog-information}"
    
    if command -v notify-send >/dev/null 2>&1; then
        notify-send -i "$icon" "$title" "$message"
    fi
}

# Main function
main() {
    echo "🚀 AI Wallpaper Selector starting..."
    
    # Select wallpaper
    local selected_wallpaper
    selected_wallpaper=$(select_wallpaper_with_rofi)
    
    if [[ $? -ne 0 || -z "$selected_wallpaper" ]]; then
        show_notification "AI Colors" "No wallpaper selected" "dialog-warning"
        exit 1
    fi
    
    # Apply AI colors
    echo "📁 Selected: $selected_wallpaper"
    
    # Show notification that processing started
    show_notification "AI Colors" "Processing $(basename "$selected_wallpaper")..." "dialog-information"
    
    if apply_ai_wallpaper "$selected_wallpaper"; then
        echo "✅ AI wallpaper application completed successfully"
        show_notification "AI Colors" "Successfully applied AI colors for $(basename "$selected_wallpaper")" "dialog-information"
    else
        echo "❌ AI wallpaper application failed"
        show_notification "AI Colors" "Failed to apply AI colors" "dialog-error"
        exit 1
    fi
}

# Run main function
main "$@"