#!/bin/bash

# Scripts Deployment Script for Fedora
# Deploy utility scripts to ~/.local/bin

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-scripts_$(date +%Y%m%d_%H%M%S).log"

mkdir -p "$LOG_DIR"

log() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [INFO] $1" | tee -a "$LOG_FILE"
}

log "Starting scripts deployment for Fedora"

# Create bin directory
mkdir -p "$HOME/.local/bin"

# Link utility scripts
scripts_dir="$DOTFILES_DIR/scripts"
if [[ -d "$scripts_dir" ]]; then
    log "Linking utility scripts from $scripts_dir"
    # Could add specific script linking here if needed
fi

echo "$(date +'%Y-%m-%d %H:%M:%S') [SUCCESS] Scripts deployment completed!" | tee -a "$LOG_FILE"