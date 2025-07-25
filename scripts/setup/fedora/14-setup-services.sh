#!/bin/bash

# Services Setup Script for Fedora
# Configure and manage dotfiles services

set -euo pipefail

# Configuration
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-services_$(date +%Y%m%d_%H%M%S).log"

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

log "Starting services setup for Fedora"
log "Log file: $LOG_FILE"

# Enable essential services
log "Enabling essential services..."
services_to_enable=(
    NetworkManager
    bluetooth
    pipewire
    pipewire-pulse
)

for service in "${services_to_enable[@]}"; do
    if systemctl is-enabled "$service" &>/dev/null; then
        log "$service already enabled"
    else
        if sudo systemctl enable "$service"; then
            success "Enabled $service"
        else
            log "Failed to enable $service"
        fi
    fi
done

# Start services
log "Starting services..."
services_to_start=(
    NetworkManager
    bluetooth
    pipewire
    pipewire-pulse
)

for service in "${services_to_start[@]}"; do
    if systemctl is-active "$service" &>/dev/null; then
        log "$service already running"
    else
        if sudo systemctl start "$service"; then
            success "Started $service"
        else
            log "Failed to start $service"
        fi
    fi
done

# Configure Ollama service if installed
if command -v ollama &>/dev/null; then
    log "Configuring Ollama service..."
    sudo systemctl enable ollama || log "Ollama service enable failed"
    sudo systemctl start ollama || log "Ollama service start failed"
fi

success "Services setup completed!"
log "All essential services are configured"