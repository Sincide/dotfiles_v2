#!/bin/bash

# Dotfiles Deployment Script for Fedora
# Deploy configuration files via symlinks

set -euo pipefail

# Configuration
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-deploy_$(date +%Y%m%d_%H%M%S).log"

# Flags
SKIP_CONFIRMATION=false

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
        --help|-h) echo "Usage: $0 [--yes] [--help]"; exit 0 ;;
        *) error "Unknown option: $1" ;;
    esac
done

log "Starting dotfiles deployment for Fedora"
log "Dotfiles directory: $DOTFILES_DIR"

# Create .config directory
mkdir -p "$HOME/.config"

# Deploy configuration directories via symlinks
log "Deploying configuration directories..."
configs=(
    "hypr"
    "waybar" 
    "kitty"
    "fish"
    "matugen"
    "fuzzel"
    "dunst"
)

for config in "${configs[@]}"; do
    src_path="$DOTFILES_DIR/$config"
    dest_path="$HOME/.config/$config"
    
    if [[ -d "$src_path" ]]; then
        # Remove existing config if it exists
        if [[ -e "$dest_path" ]]; then
            if [[ -L "$dest_path" ]]; then
                rm "$dest_path"
                log "Removed existing symlink: $config"
            else
                if [[ "$SKIP_CONFIRMATION" == "false" ]]; then
                    log "WARNING: $dest_path exists and is not a symlink"
                    read -p "Replace with symlink? [y/N]: " -n 1 -r
                    echo
                    [[ ! $REPLY =~ ^[Yy]$ ]] && { log "Skipped $config"; continue; }
                fi
                rm -rf "$dest_path"
                log "Removed existing directory: $config"
            fi
        fi
        
        # Create symlink
        if ln -sf "$src_path" "$dest_path"; then
            success "Deployed $config configuration"
        else
            error "Failed to deploy $config configuration"
        fi
    else
        log "Source not found, skipping: $config"
    fi
done

# Create additional directories
log "Creating additional directories..."
mkdir -p "$HOME/.local/bin"
mkdir -p "$HOME/.local/share"

success "Dotfiles deployment completed!"
log "Configuration directories are now symlinked and active"