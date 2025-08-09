#!/usr/bin/env bash

# Phase 7: Service Setup
#
# This script sets up the user services for the Evil Space dotfiles.

set -euo pipefail

# --- Imports ---
# shellcheck source=./../utils/logging.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../utils/logging.sh"

# --- Configuration ---
readonly DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly SCRIPTS_DIR="${DOTFILES_DIR}/scripts"

# --- Functions ---
enable_user_service() {
    local service_name="$1"
    log "INFO" "Enabling user service: ${service_name}..."
    if ! systemctl --user enable "${service_name}"; then
        log "ERROR" "Failed to enable user service: ${service_name}."
        return 1
    fi
}

# --- Main Execution ---
main() {
    log "SECTION" "Phase 7: Service Setup"

    # Enable dashboard service
    enable_user_service "evil-space-dashboard.service" || return 1

    # Enable AI service
    enable_user_service "claude-monitor.service" || return 1

    # Enable media service
    enable_user_service "subdlsync.service" || return 1

    log "SUCCESS" "Service setup completed successfully."
}

main "$@"
