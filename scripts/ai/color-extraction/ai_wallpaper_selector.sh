#!/usr/bin/env bash

# AI Wallpaper Selector
# Uses rofi to select wallpaper and applies AI-generated colors
# This is the script called by the Mod+Shift+W keybinding

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
readonly WALLPAPER_DIR="$DOTFILES_DIR/assets/wallpapers"
readonly AI_COLORS_SCRIPT="$DOTFILES_DIR/scripts/ai/color-extraction/claude_colors.py"

# Function to select wallpaper interactively using rofi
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
    
    # Then, let user select wallpaper from category using rofi
    local wallpapers=$(find "$WALLPAPER_DIR/$category" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) -printf "%f\n")
    local wallpaper=$(echo "$wallpapers" | rofi -dmenu -p "🎨 AI Colors - Select from $category:")
    
    if [[ -n "$wallpaper" ]]; then
        echo "$WALLPAPER_DIR/$category/$wallpaper"
        return 0
    else
        echo "❌ No wallpaper selected"
        return 1
    fi
}

# Function to apply wallpaper using AI colors
apply_ai_wallpaper() {
    local wallpaper="$1"
    
    echo "🤖 Applying AI-generated colors for: $(basename "$wallpaper")"
    
    # Set the wallpaper using swww first
    if command -v swww >/dev/null 2>&1; then
        echo "🖼️ Setting wallpaper..."
        swww img "$wallpaper" --transition-fps 60 --transition-type grow --transition-pos center
    else
        echo "⚠️ swww not found, skipping wallpaper setting"
    fi
    
    # Apply AI colors with force enabled (including dangerous templates for complete theming)
    echo "🎨 Generating AI colors..."
    if [[ -x "$AI_COLORS_SCRIPT" ]]; then
        env CLAUDE_COLORS_FORCE=true CLAUDE_COLORS_FORCE_DANGEROUS=true "$AI_COLORS_SCRIPT" image "$wallpaper"
        local ai_exit_code=$?
        
        # Force application restart regardless of whether AI or matugen was used
        echo "🔄 Restarting applications to apply new theme..."
        local reload_script="$DOTFILES_DIR/scripts/theming/reload_apps.sh"
        if [[ -x "$reload_script" ]]; then
            "$reload_script"
        else
            echo "⚠️ Reload script not found, applications may need manual restart"
        fi
        
        return $ai_exit_code
    else
        echo "❌ AI Colors script not found or not executable: $AI_COLORS_SCRIPT"
        return 1
    fi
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