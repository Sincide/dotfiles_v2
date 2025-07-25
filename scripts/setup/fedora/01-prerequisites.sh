#!/bin/bash

# Prerequisites Installation Script for Fedora
# Install basic tools needed for dotfiles setup

set -euo pipefail

# Configuration
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-prerequisites_$(date +%Y%m%d_%H%M%S).log"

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

log "Starting Fedora prerequisites check"
log "Log file: $LOG_FILE"

# System checks
log "Checking system requirements..."

# Check Fedora
[[ ! -f /etc/fedora-release ]] && error "Not running on Fedora Linux"
success "Running on Fedora"

# Check not root
[[ $EUID -eq 0 ]] && error "Do not run as root"
success "Running as regular user"

# Check internet
if ! ping -c 1 fedoraproject.org &>/dev/null; then
    error "No internet connection"
fi
success "Internet connection available"

# Check sudo
if ! sudo -v &>/dev/null; then
    error "No sudo access"
fi
success "Sudo access available"

# Install prerequisites
log "Installing prerequisites..."

packages_needed=()

# Check for essential tools
for cmd in git curl wget; do
    if ! command -v "$cmd" &>/dev/null; then
        packages_needed+=("$cmd")
    else
        success "$cmd already installed"
    fi
done

if [[ ${#packages_needed[@]} -gt 0 ]]; then
    log "Installing: ${packages_needed[*]}"
    sudo dnf install -y "${packages_needed[@]}"
    success "Prerequisites installed successfully"
else
    log "All prerequisites already installed"
fi

success "Prerequisites check completed successfully!"