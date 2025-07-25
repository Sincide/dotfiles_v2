#!/bin/bash

# Fedora COPR Packages Installation Script
# COPR-specific packages for enhanced Hyprland experience

# Source utilities and initialize
source "$(dirname "${BASH_SOURCE[0]}")/_utils.sh"
setup_error_handling
init_script

show_help() {
    cat << EOF
Fedora COPR Packages Installation Script
This script installs packages from COPR repositories for enhanced Hyprland experience.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be installed without installing
    --yes               Skip confirmation prompts
    --debug             Enable debugging output
    --help, -h          Show this help message
EOF
}

# COPR repositories to enable
declare -ra COPR_REPOS=(
    "solopasha/hyprland"
)

# COPR packages to install
declare -ra COPR_PACKAGES=(
    # From solopasha/hyprland COPR
    "hyprland-polkit-agent"
    "hyprpicker"
    "hyprshot"
)

# Enable COPR repository
enable_copr_repo() {
    local repo="$1"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would enable COPR repository: $repo"
        return 0
    fi
    
    if repo_exists "$repo"; then
        log_success "COPR repository already enabled: $repo"
        return 0
    fi
    
    log_info "Enabling COPR repository: $repo"
    if sudo dnf copr enable -y "$repo" >> "$LOG_FILE" 2>&1; then
        log_success "Enabled COPR repository: $repo"
    else
        log_error "Failed to enable COPR repository: $repo"
        return 1
    fi
}

# Main function
main() {
    parse_common_args "$@"
    
    log_section "Fedora COPR Packages Installation"
    log_info "Enabling COPR repositories and installing packages"
    
    # Enable COPR repositories
    local failed_repos=()
    for repo in "${COPR_REPOS[@]}"; do
        if ! enable_copr_repo "$repo"; then
            failed_repos+=("$repo")
        fi
    done
    
    if [[ ${#failed_repos[@]} -gt 0 ]]; then
        log_warning "Some COPR repositories failed to enable: ${failed_repos[*]}"
        log_warning "Continuing with available repositories..."
    fi
    
    # Install COPR packages
    if install_packages "COPR" "${COPR_PACKAGES[@]}"; then
        log_success "COPR packages installation completed successfully"
    else
        log_warning "Some COPR packages failed to install (this is often expected)"
    fi
    
    log_info "COPR packages installation complete. Check log: $LOG_FILE"
}

# Run main function
main "$@"