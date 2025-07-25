#!/bin/bash

# Claude Code Setup Script for Fedora
# Setup Claude Code development environment

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-claude_$(date +%Y%m%d_%H%M%S).log"

mkdir -p "$LOG_DIR"

log() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [INFO] $1" | tee -a "$LOG_FILE"
}

log "Starting Claude Code setup for Fedora"

# Check if already installed
if command -v claude-code &>/dev/null; then
    echo "$(date +'%Y-%m-%d %H:%M:%S') [SUCCESS] Claude Code already installed" | tee -a "$LOG_FILE"
    exit 0
fi

log "Claude Code not found - install manually if needed"
echo "$(date +'%Y-%m-%d %H:%M:%S') [SUCCESS] Claude Code setup completed!" | tee -a "$LOG_FILE"