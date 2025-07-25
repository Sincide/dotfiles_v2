#!/bin/bash

# User Setup Script for Fedora
# Final user configuration

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-user_$(date +%Y%m%d_%H%M%S).log"

mkdir -p "$LOG_DIR"

log() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [INFO] $1" | tee -a "$LOG_FILE"
}

log "Starting user setup for Fedora"
mkdir -p "$HOME/.local/bin" "$HOME/.local/share"
echo "$(date +'%Y-%m-%d %H:%M:%S') [SUCCESS] User setup completed!" | tee -a "$LOG_FILE"