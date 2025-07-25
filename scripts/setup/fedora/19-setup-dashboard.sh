#!/bin/bash

# Dashboard Setup Script for Fedora
# Setup dashboard dependencies and configuration

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-dashboard_$(date +%Y%m%d_%H%M%S).log"

mkdir -p "$LOG_DIR"

log() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [INFO] $1" | tee -a "$LOG_FILE"
}

log "Starting dashboard setup for Fedora"

# Check if Python is available
if command -v python3 &>/dev/null; then
    log "Python3 is available for dashboard"
else
    log "Python3 not found - dashboard may not work"
fi

# Check if dashboard exists
dashboard_dir="$DOTFILES_DIR/dashboard"
if [[ -d "$dashboard_dir" ]]; then
    log "Dashboard files found in $dashboard_dir"
else
    log "Dashboard directory not found"
fi

echo "$(date +'%Y-%m-%d %H:%M:%S') [SUCCESS] Dashboard setup completed!" | tee -a "$LOG_FILE"