#!/bin/bash

# Fedora Setup Theming Script
# Based on existing 05-setup-theming.sh for Arch

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-setup-theming_$(date +%Y%m%d_%H%M%S).log"

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[0;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m' # No Color

# CLI flags
DRY_RUN=false
SKIP_CONFIRMATION=false

init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting Fedora theming setup - $(date)" >> "$LOG_FILE"
    echo "[LOG] Script: $SCRIPT_NAME" >> "$LOG_FILE"
}

log_info() {
    local msg="[INFO] $1"
    echo -e "${BLUE}$msg${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"
}

log_success() {
    local msg="[SUCCESS] $1"
    echo -e "${GREEN}✓ $msg${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"
}

log_error() {
    local msg="[ERROR] $1"
    echo -e "${RED}✗ $msg${NC}" >&2
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"
}

log_warning() {
    local msg="[WARNING] $1"
    echo -e "${YELLOW}⚠ $msg${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"
}

log_section() {
    local msg="$1"
    echo -e "${CYAN}=== $msg ===${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') [SECTION] $msg" >> "$LOG_FILE"
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --dry-run) DRY_RUN=true; shift ;;
            --yes) SKIP_CONFIRMATION=true; shift ;;
            --help|-h) show_help; exit 0 ;;
            *) log_error "Unknown option: $1"; show_help; exit 1 ;;
        esac
    done
}

show_help() {
    cat << EOF
Fedora Setup Theming Script

This script sets up the dynamic theming system for Hyprland.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Theming setup includes:
    • Dynamic Material Design 3 theming system
    • Wallpaper management
    • Theme templates configuration
    • Color coordination across applications

EOF
}

# Setup theming using the existing script
setup_theming() {
    log_section "Setting Up Dynamic Theming System"
    
    local original_theming_script="${DOTFILES_DIR}/scripts/setup/05-setup-theming.sh"
    
    if [[ ! -f "$original_theming_script" ]]; then
        log_error "Original theming script not found: $original_theming_script"
        exit 1
    fi
    
    if [[ ! -x "$original_theming_script" ]]; then
        chmod +x "$original_theming_script"
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would execute theming setup"
        return 0
    fi
    
    log_info "Running theming setup script..."
    
    # Prepare arguments
    local theming_args=()
    [[ "$SKIP_CONFIRMATION" == "true" ]] && theming_args+=("--yes")
    
    if "$original_theming_script" "${theming_args[@]}"; then
        log_success "Theming setup completed successfully"
    else
        log_error "Theming setup failed"
        return 1
    fi
}

# Verify theming components
verify_theming() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi
    
    log_section "Verifying Theming Setup"
    
    # Check for matugen
    if command -v matugen &>/dev/null; then
        log_success "matugen is available for dynamic theming"
    else
        log_warning "matugen not found - theming functionality will be limited"
    fi
    
    # Check theming directories
    local theming_dirs=(
        "$DOTFILES_DIR/matugen:Matugen configuration"
        "$DOTFILES_DIR/assets/wallpapers:Wallpaper assets"
        "$DOTFILES_DIR/scripts/theming:Theming scripts"
    )
    
    for dir_info in "${theming_dirs[@]}"; do
        IFS=':' read -r dir_path description <<< "$dir_info"
        
        if [[ -d "$dir_path" ]]; then
            log_success "$description directory exists"
        else
            log_warning "$description directory missing: $dir_path"
        fi
    done
    
    # Check theming scripts
    local theming_scripts=(
        "wallpaper_manager.sh"
        "dynamic_theme_switcher.sh"
    )
    
    for script in "${theming_scripts[@]}"; do
        local script_path="${DOTFILES_DIR}/scripts/theming/$script"
        if [[ -f "$script_path" ]]; then
            log_success "Theming script available: $script"
        else
            log_warning "Theming script missing: $script"
        fi
    done
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Theming Setup"
    log_info "Setting up dynamic theming system"
    log_info "Log file: $LOG_FILE"
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will set up the dynamic Material Design 3 theming system"
        read -p "Continue with theming setup? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Setup cancelled by user"
            exit 0
        fi
    fi
    
    setup_theming
    verify_theming
    
    echo ""
    log_success "🎨 Theming setup completed!"
    log_info "Dynamic theming system is now configured"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"