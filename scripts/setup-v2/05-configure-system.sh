#!/usr/bin/env bash

# Phase 5: System Configuration
#
# This script performs system-level configurations, such as setting up user
# groups and enabling services.

set -euo pipefail

# --- Imports ---
# shellcheck source=./../utils/logging.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../utils/logging.sh"

# --- Functions ---
add_user_to_group() {
    local group="$1"
    log "INFO" "Adding user to group: ${group}..."
    if ! sudo usermod -aG "${group}" "${USER}"; then
        log "ERROR" "Failed to add user to group: ${group}."
        return 1
    fi
}

# --- Main Execution ---
main() {
    log "SECTION" "Phase 5: System Configuration"

    # Add user to groups
    add_user_to_group "wheel" || return 1
    add_user_to_group "video" || return 1
    add_user_to_group "audio" || return 1
    add_user_to_group "docker" || return 1

    # Enable services
    log "INFO" "Enabling docker service..."
    if ! sudo systemctl enable docker; then
        log "ERROR" "Failed to enable docker service."
        return 1
    fi

    log "SUCCESS" "System configuration completed successfully."
}

main "$@"
