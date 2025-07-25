#!/bin/bash

# Fedora Setup Theming Script
# Sets up the dynamic theming system for Hyprland.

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

# Logging functions
log_info() { local msg="[INFO] $1"; echo -e "${BLUE}$msg${NC}"; echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"; }
log_success() { local msg="[SUCCESS] $1"; echo -e "${GREEN}✓ $msg${NC}"; echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"; }
log_error() { local msg="[ERROR] $1"; echo -e "${RED}✗ $msg${NC}" >&2; echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"; }
log_warning() { local msg="[WARNING] $1"; echo -e "${YELLOW}⚠ $msg${NC}"; echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"; }
log_section() { local msg="$1"; echo -e "${CYAN}=== $msg ===${NC}"; echo "$(date +'%Y-%m-%d %H:%M:%S') [SECTION] $msg" >> "$LOG_FILE"; }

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

EOF
}

# Check for prerequisites and install if needed
check_prerequisites() {
    log_section "Checking Theming Prerequisites"
    
    if ! command -v matugen &>/dev/null; then
        log_warning "matugen is not installed, which is required for dynamic theming."
        if [[ "$DRY_RUN" == "true" ]]; then
            log_info "[DRY RUN] Would attempt to install matugen from COPR."
            return 1
        fi
        log_info "Attempting to install matugen from COPR..."
        if sudo dnf install -y matugen; then
            log_success "matugen installed successfully."
        else
            log_error "Failed to install matugen. Dynamic theming will not be available."
            return 1
        fi
    fi

    local theme_script="$DOTFILES_DIR/scripts/theming/dynamic_theme_switcher.sh"
    if [[ ! -x "$theme_script" ]]; then
        log_error "Theme switcher script not found or not executable: $theme_script"
        log_info "This script is essential for applying themes. Please ensure it exists and is executable."
        return 1
    fi

    log_success "All theming prerequisites are met."
    return 0
}

# Setup the dynamic theming system
setup_theming() {
    log_section "Setting Up Dynamic Theming System"

    local wallpaper_dir="$DOTFILES_DIR/assets/wallpapers"
    if [[ ! -d "$wallpaper_dir" ]] || [[ -z "$(ls -A "$wallpaper_dir")" ]]; then
        log_warning "Wallpaper directory is missing or empty: $wallpaper_dir"
        if [[ "$DRY_RUN" != "true" ]]; then
            log_info "Creating a placeholder wallpaper..."
            mkdir -p "$wallpaper_dir"
            convert -size 1920x1080 xc:"#2E3440" "$wallpaper_dir/default_wallpaper.png"
            log_success "Created default wallpaper."
        fi
    fi

    log_info "Applying initial theme based on the first available wallpaper..."
    local first_wallpaper=$(find "$wallpaper_dir" -type f | head -n 1)

    if [[ -z "$first_wallpaper" ]]; then
        log_error "No wallpapers found to generate a theme."
        return 1
    fi

    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would generate and apply theme from: $first_wallpaper"
        return 0
    fi

    local theme_script="$DOTFILES_DIR/scripts/theming/dynamic_theme_switcher.sh"
    if "$theme_script" "$first_wallpaper"; then
        log_success "Initial theme applied successfully."
    else
        log_error "Failed to apply initial theme."
    fi
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Theming Setup"
    log_info "Log file: $LOG_FILE"

    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will set up the dynamic Material Design 3 theming system."
        read -p "Continue with theming setup? (Y/n): " -r
        echo
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            log_info "Setup cancelled by user."
            exit 0
        fi
    fi

    if check_prerequisites; then
        setup_theming
    else
        log_warning "Skipping theming setup due to missing prerequisites."
    fi

    echo ""
    log_success "🎨 Theming setup finished!"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made."
    fi
}

main "$@"