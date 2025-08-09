#!/usr/bin/env bash

# Phase 2: Pacman Configuration
#
# This script configures pacman, including the Chaotic-AUR repository.

set -euo pipefail

# --- Imports ---
# shellcheck source=./../utils/logging.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../utils/logging.sh"

# --- Functions ---
fix_broken_chaotic_aur() {
    log "STEP" "Checking for broken Chaotic-AUR configuration..."
    if grep -q '^\[chaotic-aur\]' /etc/pacman.conf && [[ ! -f /etc/pacman.d/chaotic-mirrorlist ]]; then
        log "WARNING" "Found broken Chaotic-AUR entry in pacman.conf without mirrorlist."
        log "INFO" "Fixing broken pacman.conf..."

        # Create backup
        sudo cp /etc/pacman.conf "/etc/pacman.conf.backup.$(date +%s)"

        # Remove broken chaotic-aur section
        sudo sed -i '/^\\\[chaotic-aur\\\\]/,/^$/d' /etc/pacman.conf
        log "SUCCESS" "Removed broken Chaotic-AUR entries from pacman.conf."
    else
        log "INFO" "No broken Chaotic-AUR configuration found."
    fi
}

fix_pacman_keyring() {
    log "STEP" "Checking pacman keyring..."
    if [[ ! -d /etc/pacman.d/gnupg ]] || ! sudo pacman-key --list-keys >/dev/null 2>&1; then
        log "WARNING" "Pacman keyring needs initialization."
        log "INFO" "Initializing pacman keyring (this may take a moment)..."

        # Remove any broken keyring
        sudo rm -rf /etc/pacman.d/gnupg

        if ! sudo pacman-key --init; then
            log "ERROR" "Failed to initialize pacman keyring."
            return 1
        fi

        log "INFO" "Populating Arch Linux keyring..."
        if ! sudo pacman-key --populate archlinux; then
            log "ERROR" "Failed to populate Arch Linux keyring."
            return 1
        fi

        log "SUCCESS" "Pacman keyring initialized successfully."
    else
        log "INFO" "Pacman keyring is already initialized."
    fi
}

setup_chaotic_aur() {
    log "STEP" "Setting up Chaotic-AUR repository..."

    # Refresh pacman keys
    log "INFO" "Refreshing pacman keys..."
    if ! sudo pacman-key --refresh-keys; then
        log "WARNING" "Failed to refresh pacman keys, continuing anyway..."
    fi

    # Import Chaotic-AUR key
    log "INFO" "Importing Chaotic-AUR GPG key..."
    if ! sudo pacman-key --recv-key 3056513887B78AEB --keyserver keyserver.ubuntu.com; then
        log "WARNING" "Failed to receive Chaotic-AUR key from keyserver.ubuntu.com, trying keys.openpgp.org..."
        if ! sudo pacman-key --recv-key 3056513887B78AEB --keyserver keys.openpgp.org; then
            log "ERROR" "Failed to receive Chaotic-AUR key from both keyservers."
            return 1
        fi
    fi

    if ! sudo pacman-key --lsign-key 3056513887B78AEB; then
        log "ERROR" "Failed to locally sign Chaotic-AUR key."
        return 1
    fi

    # Install keyring and mirrorlist packages
    log "INFO" "Installing Chaotic-AUR keyring and mirrorlist..."
    if ! sudo pacman -U --noconfirm --needed \
        "https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-keyring.pkg.tar.zst" \
        "https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-mirrorlist.pkg.tar.zst"; then
        log "ERROR" "Failed to install chaotic-keyring and chaotic-mirrorlist."
        return 1
    fi

    # Add repository to pacman.conf
    if [[ -f /etc/pacman.d/chaotic-mirrorlist ]]; then
        if ! grep -q '^\[chaotic-aur\]' /etc/pacman.conf; then
            log "INFO" "Adding Chaotic-AUR repository to pacman.conf..."
            echo -e '\n[chaotic-aur]\nInclude = /etc/pacman.d/chaotic-mirrorlist' | sudo tee -a /etc/pacman.conf >/dev/null
            log "SUCCESS" "Added Chaotic-AUR repository to pacman.conf."
        else
            log "INFO" "Chaotic-AUR repository already configured."
        fi
    else
        log "ERROR" "Chaotic-AUR mirrorlist not found after installation."
        return 1
    fi

    # Sync package database
    log "INFO" "Syncing package database..."
    if ! sudo pacman -Sy; then
        log "WARNING" "Failed to sync package database, but Chaotic-AUR should still work."
    fi

    log "SUCCESS" "Chaotic-AUR repository setup completed successfully."
}

# --- Main Execution ---
main() {
    log "SECTION" "Phase 2: Pacman Configuration"

    fix_broken_chaotic_aur || return 1
    fix_pacman_keyring || return 1
    setup_chaotic_aur || return 1

    log "SUCCESS" "Pacman configuration completed successfully."
}

main "$@"
