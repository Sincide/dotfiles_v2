#!/bin/bash

# Fedora Setup Services Script
# Manages system and user services for the Hyprland setup.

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
    • System: NetworkManager, bluetooth, acpid, upower, libvirtd, docker, gamemoded, ollama
    • User: pipewire, pipewire-pulse, wireplumber

EOF
}

manage_service() {
    local service_name="$1"
    local service_type="$2" # system or user
    local action="$3" # enable, disable, start, stop

    local cmd_prefix=""
    if [[ "$service_type" == "system" ]]; then
        cmd_prefix="sudo systemctl"
    elif [[ "$service_type" == "user" ]]; then
        # Run as the user, not root
        cmd_prefix="systemctl --user"
    else
        log_error "Invalid service type: $service_type"
        return 1
    fi

    # Check if the service exists before trying to manage it
    if ! $cmd_prefix list-unit-files | grep -q "^${service_name}.service"; then
        log_warning "Service '$service_name' not found. Skipping."
        return 0
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; {
        log_info "[DRY RUN] Would $action $service_type service: $service_name"
        return 0
    }

    log_info "${action^}ing $service_type service: $service_name"
    if $cmd_prefix "$action" "$service_name"; then
        log_success "Service $service_name ${action}ed successfully."
    else
        log_error "Failed to $action service: $service_name"
    fi
}

setup_services() {
    log_section "Setting Up System and User Services"

    # System services to enable and start
    local system_services_to_enable=(
        "NetworkManager"
        "bluetooth"
        "acpid"
        "upower"
        "libvirtd"      # For virtualization
        "docker"        # For containers
        "gamemoded"     # For gaming performance
        "ollama"        # For AI
    )

    # User services to enable and start
    local user_services_to_enable=(
        "pipewire"
        "pipewire-pulse"
        "wireplumber"
    )

    log_info "Enabling system services..."
    for service in "${system_services_to_enable[@]}"; do
        manage_service "$service" "system" "enable"
        manage_service "$service" "system" "start"
    done

    log_info "Enabling user services..."
    for service in "${user_services_to_enable[@]}"; do
        manage_service "$service" "user" "enable"
        manage_service "$service" "user" "start"
    done
}

verify_services() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi

    log_section "Verifying Service Status"

    local services_to_check=(
        "NetworkManager:system"
        "pipewire:user"
        "wireplumber:user"
        "docker:system"
        "gamemoded:system"
    )

    for service_info in "${services_to_check[@]}"; do
        IFS=':' read -r service type <<< "$service_info"
        local cmd_prefix="systemctl"
        [[ "$type" == "user" ]] && cmd_prefix="systemctl --user"

        if ! $cmd_prefix list-unit-files | grep -q "^${service}.service"; then
            continue # Skip check if service doesn't exist
        fi

        if $cmd_prefix is-active --quiet "$service"; then
            log_success "$service ($type) is active."
        else
            log_warning "$service ($type) is NOT active."
        fi
    done
}

main() {
    parse_args "$@"
    init_logging

    log_section "Fedora Services Setup"
    log_info "Configuring system and user services"
    log_info "Log file: $LOG_FILE"

    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will configure and enable system services."
        read -p "Continue with services setup? (Y/n): " -r
        echo
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            log_info "Setup cancelled by user"
            exit 0
        fi
    fi

    setup_services
    verify_services

    echo ""
    log_success "⚙️ Services setup completed!"
    log_info "System services are now configured. Some may require a reboot to function correctly."

    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    fi

    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"
