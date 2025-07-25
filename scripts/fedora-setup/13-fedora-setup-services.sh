#!/bin/bash

# Fedora Setup Services Script
# Based on existing 14-setup-services.sh for Arch

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-setup-services_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora services setup - $(date)" >> "$LOG_FILE"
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
Fedora Setup Services Script

This script configures and manages system services for the Hyprland setup.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Services configured:
    • Essential system services (NetworkManager, audio)
    • Development services (Docker)
    • AI services (Ollama)
    • User service management functions

EOF
}

# Setup services using the existing script
setup_services() {
    log_section "Setting Up System Services"
    
    local original_services_script="${DOTFILES_DIR}/scripts/setup/14-setup-services.sh"
    
    if [[ ! -f "$original_services_script" ]]; then
        log_error "Original services script not found: $original_services_script"
        exit 1
    fi
    
    if [[ ! -x "$original_services_script" ]]; then
        chmod +x "$original_services_script"
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would execute services setup"
        return 0
    fi
    
    log_info "Running services setup script..."
    
    # Prepare arguments
    local services_args=()
    [[ "$SKIP_CONFIRMATION" == "true" ]] && services_args+=("--yes")
    
    if "$original_services_script" "${services_args[@]}"; then
        log_success "Services setup completed successfully"
    else
        log_error "Services setup failed"
        return 1
    fi
}

# Verify key services
verify_services() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi
    
    log_section "Verifying Service Status"
    
    # Check essential system services
    local system_services=(
        "NetworkManager:Network management"
        "pipewire:Audio system"
    )
    
    for service_info in "${system_services[@]}"; do
        IFS=':' read -r service description <<< "$service_info"
        
        if systemctl is-active --quiet "$service" 2>/dev/null; then
            log_success "$description ($service) is active"
        else
            log_warning "$description ($service) is not active"
        fi
    done
    
    # Check user services
    local user_services=(
        "pipewire-pulse:Audio system (user)"
        "wireplumber:Audio session manager"
    )
    
    for service_info in "${user_services[@]}"; do
        IFS=':' read -r service description <<< "$service_info"
        
        if systemctl --user is-active --quiet "$service" 2>/dev/null; then
            log_success "$description ($service) is active"
        else
            log_warning "$description ($service) is not active"
        fi
    done
    
    # Check if services function is available in fish
    if command -v fish &>/dev/null; then
        if fish -c "functions -q services" 2>/dev/null; then
            log_success "Services management function is available"
        else
            log_info "Services management function will be available after shell restart"
        fi
    fi
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Services Setup"
    log_info "Configuring system and user services"
    log_info "Log file: $LOG_FILE"
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will configure and enable system services"
        read -p "Continue with services setup? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Setup cancelled by user"
            exit 0
        fi
    fi
    
    setup_services
    verify_services
    
    echo ""
    log_success "⚙️ Services setup completed!"
    log_info "System services are now configured"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"