#!/bin/bash

# Fedora Flatpak Applications Installation Script

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-flatpak-apps_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora flatpak apps installation - $(date)" >> "$LOG_FILE"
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
Fedora Flatpak Applications Installation Script

This script installs applications from Flathub using Flatpak.

Usage: $0 [OPTIONS]

Applications installed:
    • Discord - Communication
    • Signal - Secure messaging
    • Bitwarden - Password manager
    • FileBot - Media renaming tool
    • Brave Browser - Privacy-focused browser

EOF
}

ensure_flatpak_ready() {
    log_section "Ensuring Flatpak is Ready"
    
    # Check if flatpak is available
    if ! command -v flatpak &>/dev/null; then
        log_error "Flatpak not found - please run repository setup first"
        exit 1
    fi
    
    log_success "Flatpak command is available"
    
    # Check if Flathub is configured
    if flatpak remote-list --user 2>/dev/null | grep -q flathub; then
        log_success "Flathub repository is configured (user)"
        return 0
    elif flatpak remote-list --system 2>/dev/null | grep -q flathub; then
        log_success "Flathub repository is configured (system)"
        return 0
    else
        log_error "Flathub repository not configured"
        log_error "Please run 02-fedora-repositories.sh first"
        exit 1
    fi
}

install_flatpaks() {
    local flatpaks=(
        "com.discordapp.Discord"
        "org.signal.Signal"
        "com.bitwarden.desktop"
        "net.filebot.FileBot"
        "com.brave.Browser"
    )
    
    log_section "Installing Flatpak Applications (${#flatpaks[@]} apps)"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would install:"
        for app in "${flatpaks[@]}"; do
            echo "  • $app"
        done
        return 0
    fi
    
    local failed_apps=()
    local installed_count=0
    
    for app in "${flatpaks[@]}"; do
        log_info "Installing Flatpak: $app"
        
        set +e
        # Try user install first, then system install
        if flatpak install --user -y flathub "$app" 2>/dev/null; then
            log_success "$app installed successfully (user)"
            installed_count=$((installed_count + 1))
        elif sudo flatpak install --system -y flathub "$app" 2>/dev/null; then
            log_success "$app installed successfully (system)"
            installed_count=$((installed_count + 1))
        else
            log_warning "Failed to install Flatpak: $app"
            failed_apps+=("$app")
        fi
        set -e
    done
    
    echo
    log_success "Flatpak Apps: $installed_count/${#flatpaks[@]} applications processed"
    
    if [[ ${#failed_apps[@]} -gt 0 ]]; then
        log_warning "Failed Flatpak applications:"
        for app in "${failed_apps[@]}"; do
            echo -e "  ${RED}✗ $app${NC}"
        done
        return 1
    fi
    
    return 0
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Flatpak Applications Installation"
    log_info "Installing applications from Flathub"
    log_info "Log file: $LOG_FILE"
    
    ensure_flatpak_ready
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will install 5 Flatpak applications from Flathub"
        read -p "Continue with Flatpak applications installation? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Installation cancelled by user"
            exit 0
        fi
    fi
    
    install_flatpaks
    
    echo ""
    log_success "📱 Flatpak applications installation completed!"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no applications were installed"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"