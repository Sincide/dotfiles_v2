#!/usr/bin/env bash

# Phase 1: System Requirements Check
#
# This script checks if the system meets the requirements for the Evil Space
# dotfiles installation.

set -euo pipefail

# --- Imports ---
# shellcheck source=./../utils/logging.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../utils/logging.sh"

# --- Functions ---
check_root() {
    log "STEP" "Checking for root user..."
    if [[ $EUID -eq 0 ]]; then
        log "ERROR" "This script must not be run as root."
        return 1
    fi
    log "SUCCESS" "Not running as root."
}

check_distro() {
    log "STEP" "Checking for Arch Linux..."
    if [[ ! -f /etc/arch-release ]]; then
        log "ERROR" "This script is intended for Arch Linux only."
        return 1
    fi
    log "SUCCESS" "Arch Linux detected."
}

check_internet() {
    log "STEP" "Checking for internet connection..."
    if ! ping -c 1 -W 5 archlinux.org &> /dev/null; then
        log "ERROR" "No internet connection."
        return 1
    fi
    log "SUCCESS" "Internet connection is available."
}

check_sudo() {
    log "STEP" "Checking for sudo privileges..."
    if ! sudo -n true 2> /dev/null; then
        log "ERROR" "Sudo privileges are required."
        return 1
    fi
    log "SUCCESS" "Sudo privileges are available."
}

# --- Main Execution ---
main() {
    log "SECTION" "Phase 1: System Requirements Check"

    check_root || return 1
    check_distro || return 1
    check_internet || return 1
    check_sudo || return 1

    log "SUCCESS" "All system requirements are met."
}

main "$@"
