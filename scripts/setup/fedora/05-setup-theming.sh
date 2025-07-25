#!/bin/bash

# Theming System Setup Script for Fedora
# Configure dynamic theming system

set -euo pipefail

# Configuration
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-theming_$(date +%Y%m%d_%H%M%S).log"

# Flags
SKIP_CONFIRMATION=false
DRY_RUN=false

mkdir -p "$LOG_DIR"

# Simple logging
log() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [INFO] $1" | tee -a "$LOG_FILE"
}

error() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [ERROR] $1" | tee -a "$LOG_FILE" >&2
    exit 1
}

success() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [SUCCESS] $1" | tee -a "$LOG_FILE"
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --yes) SKIP_CONFIRMATION=true; shift ;;
        --dry-run) DRY_RUN=true; shift ;;
        --help|-h) echo "Usage: $0 [--yes] [--dry-run] [--help]"; exit 0 ;;
        *) error "Unknown option: $1" ;;
    esac
done

log "Starting theming system setup for Fedora"
log "Log file: $LOG_FILE"

# Check prerequisites
log "Checking prerequisites..."
if ! command -v matugen &>/dev/null; then
    error "matugen not installed. Install theming packages first"
fi
success "matugen is available"

# Setup directories
log "Setting up theming directories..."
theme_dirs=(
    "$HOME/.config/matugen"
    "$HOME/.local/share/wallpapers"
    "$HOME/.themes"
    "$HOME/.icons"
)

for dir in "${theme_dirs[@]}"; do
    if [[ "$DRY_RUN" == "true" ]]; then
        log "[DRY RUN] Would create: $dir"
    else
        mkdir -p "$dir" && success "Created: $dir"
    fi
done

# Setup wallpapers
log "Setting up wallpaper collection..."
wallpaper_source="$DOTFILES_DIR/assets/wallpapers"
wallpaper_target="$HOME/.local/share/wallpapers/dotfiles"

if [[ ! -d "$wallpaper_source" ]]; then
    log "Wallpaper collection not found, skipping"
else
    if [[ "$DRY_RUN" == "true" ]]; then
        log "[DRY RUN] Would link: $wallpaper_source → $wallpaper_target"
    else
        ln -sf "$wallpaper_source" "$wallpaper_target"
        success "Wallpaper collection linked"
    fi
fi

# Create theme restart utility
log "Creating theme restart utility..."
bin_dir="$HOME/.local/bin"
theme_script="$bin_dir/restart-theme"

if [[ "$DRY_RUN" == "true" ]]; then
    log "[DRY RUN] Would create: $theme_script"
else
    mkdir -p "$bin_dir"
    cat > "$theme_script" << 'EOF'
#!/bin/bash
# Restart theming applications after theme change

echo "Restarting theming applications..."
pkill waybar dunst 2>/dev/null || true
sleep 0.5

waybar > /dev/null 2>&1 &
[[ -f "$HOME/.config/waybar/config-bottom" ]] && waybar -c ~/.config/waybar/config-bottom -s ~/.config/waybar/style-bottom.css > /dev/null 2>&1 &
dunst > /dev/null 2>&1 &

command -v hyprctl &>/dev/null && hyprctl reload 2>/dev/null || true
command -v notify-send &>/dev/null && notify-send "Theme Updated" "Applications reloaded" || true

echo "Theme restart completed!"
EOF
    chmod +x "$theme_script"
    success "Theme restart utility created"
fi

success "Theming system setup completed!"
log "Use 'restart-theme' command to apply theme changes"