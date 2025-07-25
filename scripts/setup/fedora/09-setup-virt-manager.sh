#!/bin/bash

# Virtualization Setup Script for Fedora
# Setup KVM/QEMU virtualization with virt-manager

set -euo pipefail

# Configuration
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-virt_$(date +%Y%m%d_%H%M%S).log"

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

log "Starting virtualization setup for Fedora"
log "Log file: $LOG_FILE"

# Check if already setup
if groups | grep -q libvirt && command -v virt-manager &>/dev/null; then
    success "Virtualization already configured"
    exit 0
fi

# Install virtualization packages
log "Installing virtualization packages..."
virt_packages=(
    qemu-kvm
    libvirt
    virt-manager
    virt-viewer
    bridge-utils
)

if sudo dnf install -y "${virt_packages[@]}"; then
    success "Virtualization packages installed"
else
    error "Failed to install virtualization packages"
fi

# Enable services
log "Enabling virtualization services..."
sudo systemctl enable libvirtd
sudo systemctl start libvirtd

# Add user to libvirt group
log "Adding user to libvirt group..."
sudo usermod -aG libvirt "$USER"

success "Virtualization setup completed!"
log "Log out and back in for group changes to take effect"
log "Use virt-manager to create virtual machines"