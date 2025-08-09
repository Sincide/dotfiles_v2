#!/usr/bin/env bash

# Phase 6: Theming Setup
#
# This script sets up the theming for the Evil Space dotfiles.

set -euo pipefail

# --- Imports ---
# shellcheck source=./../utils/logging.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../utils/logging.sh"

# --- Configuration ---
readonly DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly THEMES_DIR="${DOTFILES_DIR}/config/themes"

# --- Functions ---
install_theme() {
    local theme_dir="$1"
    local theme_name
    theme_name=$(basename "$theme_dir")

    log "INFO" "Installing theme: ${theme_name}..."
    if ! sudo cp -r "${theme_dir}" /usr/share/themes/; then
        log "ERROR" "Failed to install theme: ${theme_name}."
        return 1
    fi
}

# --- Main Execution ---
main() {
    log "SECTION" "Phase 6: Theming Setup"

    # Install GTK themes
    for theme in "${THEMES_DIR}/assets"/*; do
        install_theme "${theme}" || return 1
    done

    # Set GTK theme
    log "INFO" "Setting GTK theme..."
    if ! gsettings set org.gnome.desktop.interface gtk-theme "Graphite-Dark"; then
        log "ERROR" "Failed to set GTK theme."
        return 1
    fi

    # Set icon theme
    log "INFO" "Setting icon theme..."
    if ! gsettings set org.gnome.desktop.interface icon-theme "Tela-circle-dark"; then
        log "ERROR" "Failed to set icon theme."
        return 1
    fi

    # Set cursor theme
    log "INFO" "Setting cursor theme..."
    if ! gsettings set org.gnome.desktop.interface cursor-theme "Bibata-Modern-Ice"; then
        log "ERROR" "Failed to set cursor theme."
        return 1
    fi

    log "SUCCESS" "Theming setup completed successfully."
}

main "$@"
