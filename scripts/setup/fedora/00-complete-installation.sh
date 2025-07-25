#!/bin/bash

# Complete Dotfiles Installation Script for Fedora
# Simple orchestration of the entire installation process

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-install_$(date +%Y%m%d_%H%M%S).log"

# Flags
DRY_RUN=false
SKIP_CONFIRMATION=false

# Ensure log directory exists
mkdir -p "$LOG_DIR"

# Simple logging
log() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') $1" | tee -a "$LOG_FILE"
}

error() {
    echo "ERROR: $1" | tee -a "$LOG_FILE" >&2
    exit 1
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --dry-run) DRY_RUN=true; shift ;;
        --yes) SKIP_CONFIRMATION=true; shift ;;
        --help|-h) echo "Usage: $0 [--dry-run] [--yes] [--help]"; exit 0 ;;
        *) error "Unknown option: $1" ;;
    esac
done

# Check if running as root
[[ $EUID -eq 0 ]] && error "Do not run as root"

# Run a setup script
run_script() {
    local script="$1"
    local script_path="$SCRIPT_DIR/$script"
    
    log "Running: $script"
    
    [[ ! -f "$script_path" ]] && { log "Script not found: $script"; return 1; }
    [[ ! -x "$script_path" ]] && chmod +x "$script_path"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log "[DRY RUN] Would execute: $script"
        return 0
    fi
    
    local args=()
    [[ "$SKIP_CONFIRMATION" == "true" ]] && args+=(--yes)
    
    if "$script_path" "${args[@]}"; then
        log "Completed: $script"
    else
        error "Failed: $script"
    fi
}

# Main installation
main() {
    log "Starting Fedora dotfiles installation"
    log "Log file: $LOG_FILE"
    
    # Confirm installation
    if [[ "$SKIP_CONFIRMATION" == "false" && "$DRY_RUN" == "false" ]]; then
        echo "This will install a complete Fedora + Hyprland desktop environment."
        read -p "Continue? [y/N]: " -n 1 -r
        echo
        [[ ! $REPLY =~ ^[Yy]$ ]] && { log "Cancelled by user"; exit 0; }
    fi
    
    # Phase 1: System setup
    run_script "01-prerequisites.sh"
    run_script "02-setup-rpm-fusion.sh"
    run_script "03-install-packages.sh"
    
    # Phase 2: Configuration deployment (must come before theming)
    run_script "04-deploy-dotfiles.sh"
    
    # Phase 3: System configuration
    [[ -f "$SCRIPT_DIR/13-setup-user-groups.sh" ]] && run_script "13-setup-user-groups.sh"
    
    # Phase 4: Optional features
    [[ -f "$SCRIPT_DIR/05-setup-theming.sh" ]] && run_script "05-setup-theming.sh"
    [[ -f "$SCRIPT_DIR/08-setup-ollama.sh" ]] && run_script "08-setup-ollama.sh"
    [[ -f "$SCRIPT_DIR/09-setup-virt-manager.sh" ]] && run_script "09-setup-virt-manager.sh"
    
    log "Installation completed successfully!"
    echo "Next steps:"
    echo "  1. Log out and back in"
    echo "  2. Start Hyprland: Hyprland"
    echo "  3. Check log: $LOG_FILE"
}

main "$@"