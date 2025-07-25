#!/bin/bash

# Fedora Prerequisites Check Script
# Validates system requirements and dependencies

# Source utilities and initialize
source "$(dirname "${BASH_SOURCE[0]}")/_utils.sh"
setup_error_handling
init_script

show_help() {
    cat << EOF
Fedora Prerequisites Check Script
This script validates system requirements and dependencies before installation.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be checked without making changes
    --yes               Skip confirmation prompts
    --debug             Enable debugging output
    --help, -h          Show this help message
EOF
}

# Check system requirements
check_system_requirements() {
    log_section "System Requirements Check"
    
    # Check available disk space (warn if less than 10GB, recommend 20GB)
    local available_space=$(df -BG / | awk 'NR==2 {print $4}' | sed 's/G//')
    log_info "Available disk space: ${available_space}GB"
    
    if [[ $available_space -lt 5 ]]; then
        log_error "Very low disk space. At least 5GB required for basic installation, found ${available_space}GB"
        return 1
    elif [[ $available_space -lt 10 ]]; then
        log_warning "Low disk space (${available_space}GB). May not be sufficient for full installation with all packages"
        log_warning "Consider freeing up space or using --minimal installation mode"
    elif [[ $available_space -lt 20 ]]; then
        log_warning "Limited disk space (${available_space}GB). 20GB+ recommended for full installation"
    else
        log_success "Sufficient disk space available (${available_space}GB)"
    fi
    
    # Check RAM (minimum 4GB recommended)
    local total_ram=$(free -g | awk 'NR==2{print $2}' 2>/dev/null || echo "0")
    log_info "Total RAM: ${total_ram}GB"
    
    if [[ $total_ram -lt 2 ]]; then
        log_warning "Very low RAM detected (${total_ram}GB). May cause performance issues"
    elif [[ $total_ram -lt 4 ]]; then
        log_warning "Low RAM detected (${total_ram}GB). 4GB or more recommended for optimal performance"
    else
        log_success "Sufficient RAM available (${total_ram}GB)"
    fi
    
    # Check if running under Wayland or X11
    if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
        log_success "Running under Wayland session"
    elif [[ -n "${DISPLAY:-}" ]]; then
        log_info "Running under X11 session (Hyprland will run in Wayland)"
    else
        log_info "Running in TTY/console mode (expected for installation)"
    fi
}

# Check essential commands
check_essential_commands() {
    log_section "Essential Commands Check"
    
    local missing_commands=()
    local essential_commands=("sudo" "dnf" "systemctl" "curl" "git")
    
    for cmd in "${essential_commands[@]}"; do
        if command -v "$cmd" >/dev/null 2>&1; then
            log_success "Found command: $cmd"
        else
            log_error "Missing essential command: $cmd"
            missing_commands+=("$cmd")
        fi
    done
    
    if [[ ${#missing_commands[@]} -gt 0 ]]; then
        log_error "Missing essential commands: ${missing_commands[*]}"
        log_error "Please install missing commands before proceeding"
        return 1
    fi
    
    log_success "All essential commands are available"
}

# Check user permissions
check_user_permissions() {
    log_section "User Permissions Check"
    
    # Check if user has sudo privileges
    if sudo -n true 2>/dev/null; then
        log_success "User has passwordless sudo privileges"
    elif sudo -v 2>/dev/null; then
        log_success "User has sudo privileges (may require password)"
    else
        log_error "User does not have sudo privileges"
        log_error "Please ensure your user is in the 'wheel' group and can use sudo"
        return 1
    fi
    
    # Check if user is in common groups
    local user_groups=$(groups)
    log_info "User groups: $user_groups"
    
    if [[ $user_groups =~ wheel ]]; then
        log_success "User is in 'wheel' group"
    else
        log_warning "User is not in 'wheel' group - this may cause permission issues"
    fi
}

# Check network connectivity
check_network() {
    log_section "Network Connectivity Check"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would check network connectivity"
        return 0
    fi
    
    # Test DNS resolution
    if nslookup fedoraproject.org >/dev/null 2>&1; then
        log_success "DNS resolution working"
    else
        log_error "DNS resolution failed"
        return 1
    fi
    
    # Test HTTP connectivity
    if curl -s --max-time 10 https://fedoraproject.org >/dev/null; then
        log_success "HTTP connectivity working"
    else
        log_error "HTTP connectivity failed"
        return 1
    fi
    
    # Test package manager connectivity
    if dnf repolist --enabled >/dev/null 2>&1; then
        log_success "Package manager connectivity working"
    else
        log_error "Package manager connectivity failed"
        return 1
    fi
}

# Check and update system
update_system() {
    log_section "System Update Check"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would check for system updates"
        return 0
    fi
    
    log_info "Checking for system updates..."
    if sudo dnf check-update --quiet; then
        log_success "System is up to date"
    else
        local update_exit_code=$?
        if [[ $update_exit_code -eq 100 ]]; then
            log_info "System updates are available"
            
            if confirm "Would you like to update the system before proceeding?"; then
                log_info "Updating system packages..."
                if sudo dnf upgrade -y; then
                    log_success "System updated successfully"
                else
                    log_error "System update failed"
                    return 1
                fi
            else
                log_warning "Proceeding without system update (not recommended)"
            fi
        else
            log_error "Failed to check for updates (exit code: $update_exit_code)"
            return 1
        fi
    fi
}

# Main function
main() {
    parse_common_args "$@"
    
    log_section "Fedora Prerequisites Check"
    log_info "Validating system requirements and dependencies"
    
    # Run all prerequisite checks
    local critical_failures=0
    local warnings=0
    local total_checks=5
    
    # Critical checks that must pass
    check_essential_commands || ((critical_failures++))
    check_user_permissions || ((critical_failures++))
    check_network || ((critical_failures++))
    
    # Informational checks that can have warnings
    check_system_requirements || ((warnings++))
    update_system || ((warnings++))
    
    # Summary
    log_section "Prerequisites Check Summary"
    
    if [[ $critical_failures -eq 0 ]]; then
        if [[ $warnings -eq 0 ]]; then
            log_success "All prerequisite checks passed! System is ready for installation."
        else
            log_success "Critical checks passed. Some warnings noted but installation can proceed."
            log_info "Warnings: $warnings (see above for details)"
        fi
    else
        log_error "Critical prerequisite checks failed: $critical_failures"
        log_error "Please address the critical issues above before proceeding."
        exit 1
    fi
    
    log_info "Prerequisites check complete. Check log: $LOG_FILE"
}

# Run main function
main "$@"