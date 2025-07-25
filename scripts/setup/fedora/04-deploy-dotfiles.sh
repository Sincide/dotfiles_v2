#!/bin/bash

# Dotfiles Deployment Script for Fedora
# Deploy configuration files via symlinks

set -euo pipefail

# Configuration
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-deploy_$(date +%Y%m%d_%H%M%S).log"

mkdir -p "$LOG_DIR"

# Simple logging
log() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [INFO] $1" | tee -a "$LOG_FILE"
}

success() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [SUCCESS] $1" | tee -a "$LOG_FILE"
}

log "Starting dotfiles deployment for Fedora"
log "Dotfiles directory: $DOTFILES_DIR"

# Create config directories
log "Creating configuration directories..."
config_dirs=(
    "$HOME/.config/hypr"
    "$HOME/.config/waybar"
    "$HOME/.config/kitty"
    "$HOME/.config/fish"
    "$HOME/.config/matugen"
)

for dir in "${config_dirs[@]}"; do
    mkdir -p "$dir"
done

# Deploy main configs
log "Deploying configuration files..."
configs=(
    "hypr:$HOME/.config/hypr"
    "waybar:$HOME/.config/waybar"
    "kitty:$HOME/.config/kitty"
    "fish:$HOME/.config/fish"
    "matugen:$HOME/.config/matugen"
)

for config in "${configs[@]}"; do
    src="${config%:*}"
    dest="${config#*:}"
    src_path="$DOTFILES_DIR/$src"
    
    if [[ -d "$src_path" ]]; then
        ln -sf "$src_path"/* "$dest/"
        log "Deployed $src config files"
    fi
done

success "Dotfiles deployment completed!"
log "Configuration files are now active"