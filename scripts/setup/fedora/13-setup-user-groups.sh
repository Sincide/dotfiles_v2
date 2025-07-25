#!/bin/bash

# User Groups Setup Script for Fedora
# Configure necessary user groups for the dotfiles system

set -euo pipefail

# Configuration
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-groups_$(date +%Y%m%d_%H%M%S).log"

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

log "Starting user groups setup for Fedora"
log "Log file: $LOG_FILE"

# Groups to add user to
groups_to_add=(
    wheel
    audio
    video
    storage
    optical
    network
    power
    scanner
    lp
)

# Add user to groups
log "Adding user to necessary groups..."
for group in "${groups_to_add[@]}"; do
    if groups | grep -q "$group"; then
        log "$USER already in $group group"
    else
        if sudo usermod -aG "$group" "$USER"; then
            success "Added $USER to $group group"
            USER_GROUPS_CHANGED=true
        else
            log "Failed to add $USER to $group group (group may not exist)"
        fi
    fi
done

# Show current groups
log "Current user groups: $(groups)"

success "User groups setup completed!"
if [[ "${USER_GROUPS_CHANGED:-false}" == "true" ]]; then
    log "Log out and back in for group changes to take effect"
fi