#!/usr/bin/env bash

# Phase 4: Dotfiles Deployment
#
# This script deploys the dotfiles to the user's home directory by creating
# symlinks.

set -euo pipefail

# --- Imports ---
# shellcheck source=./../utils/logging.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../utils/logging.sh"

# --- Configuration ---
readonly DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly CONFIG_DIR="${DOTFILES_DIR}/config"
readonly HOME_DIR="${HOME}"

# --- Functions ---
link_dotfile() {
    local src="$1"
    local dest="$2"

    if [[ -e "$dest" ]]; then
        log "WARNING" "File already exists: $dest. Backing up."
        mv "$dest" "${dest}.bak"
    fi

    log "INFO" "Linking $src to $dest..."
    if ! ln -s "$src" "$dest"; then
        log "ERROR" "Failed to link $src to $dest."
        return 1
    fi
}

# --- Main Execution ---
main() {
    log "SECTION" "Phase 4: Dotfiles Deployment"

    # Link config files
    for dir in "${CONFIG_DIR}"/*; do
        local dirname
        dirname=$(basename "$dir")
        link_dotfile "${CONFIG_DIR}/${dirname}" "${HOME_DIR}/.config/${dirname}" || return 1
    done

    # Link other dotfiles
    link_dotfile "${DOTFILES_DIR}/.gitignore" "${HOME_DIR}/.gitignore" || return 1

    log "SUCCESS" "Dotfiles deployment completed successfully."
}

main "$@"
