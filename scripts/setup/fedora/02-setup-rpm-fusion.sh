#!/bin/bash

# RPM Fusion Repository Setup Script for Fedora
# Setup RPM Fusion repository for additional packages

set -euo pipefail

# Configuration
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-rpm-fusion_$(date +%Y%m%d_%H%M%S).log"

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

log "Starting RPM Fusion setup for Fedora"
log "Log file: $LOG_FILE"

# Check prerequisites
log "Checking prerequisites..."
[[ ! -f /etc/fedora-release ]] && error "Not running on Fedora"
command -v dnf >/dev/null || error "dnf not found"
sudo -v || error "No sudo access"

# Check if already configured
if dnf repolist | grep -q 'rpmfusion'; then
    success "RPM Fusion is already configured"
    exit 0
fi

# Setup RPM Fusion
log "Setting up RPM Fusion repository..."
log "RPM Fusion provides packages not available in default Fedora repositories"

# Ask confirmation
if [[ "$SKIP_CONFIRMATION" == "false" ]]; then
    read -p "Add RPM Fusion repository? [y/N]: " -n 1 -r
    echo
    [[ ! $REPLY =~ ^[Yy]$ ]] && { log "Skipping RPM Fusion setup"; exit 0; }
fi

# Install RPM Fusion repositories
log "Installing RPM Fusion free and nonfree repositories..."
FEDORA_VERSION=$(rpm -E %fedora)

if sudo dnf install -y \
    "https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-${FEDORA_VERSION}.noarch.rpm" \
    "https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${FEDORA_VERSION}.noarch.rpm"; then
    success "RPM Fusion repositories installed"
else
    error "Failed to install RPM Fusion repositories"
fi

# Update package database
log "Updating package database..."
sudo dnf check-update || log "Package database updated (non-zero exit is normal)"

success "RPM Fusion setup completed successfully!"
log "Additional packages are now available for installation"