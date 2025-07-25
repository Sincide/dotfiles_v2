#!/bin/bash

# Package Installation Script for Fedora
# Install all necessary packages for Hyprland setup

set -euo pipefail

# Configuration
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-packages_$(date +%Y%m%d_%H%M%S).log"

# Flags
SKIP_CONFIRMATION=false
DRY_RUN=false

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
        --dry-run) DRY_RUN=true; shift ;;
        --help|-h) echo "Usage: $0 [--yes] [--dry-run] [--help]"; exit 0 ;;
        *) error "Unknown option: $1" ;;
    esac
done

log "Starting package installation for Fedora"
log "Log file: $LOG_FILE"

# Check prerequisites
log "Checking prerequisites..."
[[ ! -f /etc/fedora-release ]] && error "Not running on Fedora"
command -v dnf >/dev/null || error "dnf not found"
sudo -v || error "No sudo access"

# Enable COPR repository for Hyprland
log "Enabling Hyprland COPR repository..."
if [[ "$DRY_RUN" == "false" ]]; then
    sudo dnf copr enable -y solopasha/hyprland || log "COPR already enabled or failed"
fi

# Package categories
ESSENTIAL_PACKAGES=(
    # Core system
    hyprland waybar kitty fuzzel dunst
    # Fonts and media
    google-noto-fonts-common google-noto-emoji-fonts
    # Tools
    git curl wget fish zsh
    # Development
    gcc gcc-c++ make cmake ninja-build
    # Graphics
    mesa-dri-drivers
)

DEVELOPMENT_PACKAGES=(
    nodejs npm python3-pip
    rust cargo
    neovim vim
)

THEMING_PACKAGES=(
    matugen papirus-icon-theme
    gtk3-devel gtk4-devel
)

MULTIMEDIA_PACKAGES=(
    ffmpeg gstreamer1-plugins-base
    pipewire-alsa pipewire-pulse
)

# Install packages function
install_packages() {
    local category="$1"
    local -n packages=$2
    
    log "Installing $category packages (${#packages[@]} packages)..."
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log "[DRY RUN] Would install: ${packages[*]}"
        return 0
    fi
    
    if sudo dnf install -y "${packages[@]}"; then
        success "$category packages installed successfully"
    else
        error "Failed to install $category packages"
    fi
}

# Main installation
log "Starting package installation..."

install_packages "Essential" ESSENTIAL_PACKAGES
install_packages "Development" DEVELOPMENT_PACKAGES
install_packages "Theming" THEMING_PACKAGES
install_packages "Multimedia" MULTIMEDIA_PACKAGES

success "All packages installed successfully!"
log "Package installation completed"