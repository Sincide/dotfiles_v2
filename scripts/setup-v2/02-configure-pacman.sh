#!/usr/bin/env bash

# Phase 2: Pacman Configuration
#
# This script configures pacman, including the Chaotic-AUR repository.

set -euo pipefail

# --- Imports ---
# shellcheck source=./../utils/logging.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../utils/logging.sh"

# --- Functions ---
setup_chaotic_aur() {
    log "STEP" "Setting up Chaotic-AUR repository..."

    # Import Chaotic-AUR key
    log "INFO" "Importing Chaotic-AUR GPG key..."
    sudo pacman-key --recv-key 3056513887B78AEB --keyserver keyserver.ubuntu.com
    sudo pacman-key --lsign-key 3056513887B78AEB

    # Install keyring and mirrorlist packages
    log "INFO" "Installing Chaotic-AUR keyring and mirrorlist..."
    sudo pacman -U --noconfirm --needed \
        "https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-keyring.pkg.tar.zst" \
        "https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-mirrorlist.pkg.tar.zst"

    # Add repository to pacman.conf
    log "INFO" "Adding Chaotic-AUR repository to pacman.conf..."
    echo -e '\n[chaotic-aur]\nInclude = /etc/pacman.d/chaotic-mirrorlist' | sudo tee -a /etc/pacman.conf >/dev/null

    # Sync package database
    log "INFO" "Syncing package database..."
    sudo pacman -Sy

    log "SUCCESS" "Chaotic-AUR repository setup completed successfully."
}

# --- Main Execution ---
main() {
    log "SECTION" "Phase 2: Pacman Configuration"

    setup_chaotic_aur || return 1

    log "SUCCESS" "Pacman configuration completed successfully."
}

main "$@"