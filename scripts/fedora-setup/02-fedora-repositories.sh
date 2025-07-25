#!/bin/bash

# Fedora Repository Setup Script
# Sets up RPM Fusion, COPR repositories, and Flathub

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-repositories_$(date +%Y%m%d_%H%M%S).log"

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

# Initialize logging
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting Fedora repository setup - $(date)" >> "$LOG_FILE"
    echo "[LOG] Script: $SCRIPT_NAME" >> "$LOG_FILE"
}

# Logging functions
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

# Parse command line arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            --yes)
                SKIP_CONFIRMATION=true
                shift
                ;;
            --help|-h)
                show_help
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                show_help
                exit 1
                ;;
        esac
    done
}

show_help() {
    cat << EOF
Fedora Repository Setup Script

This script sets up additional repositories needed for the Hyprland desktop setup.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Repositories configured:
    • RPM Fusion Free - Additional free software packages
    • RPM Fusion Non-Free - Proprietary software and codecs
    • solopasha/hyprland COPR - Hyprland ecosystem packages
    • Flathub - Flatpak applications

EOF
}

# Check if repository exists
repo_exists() {
    local repo_name="$1"
    [[ -f "/etc/yum.repos.d/${repo_name}.repo" ]]
}

# Check if COPR repository exists (multiple naming patterns)
copr_exists() {
    local copr_name="$1"
    
    # Check multiple file naming patterns for COPR repositories
    local patterns=(
        "_copr:copr.fedorainfracloud.org:${copr_name}"
        "copr:copr.fedorainfracloud.org:${copr_name}"
        "_copr_${copr_name/\//_}"
        "copr_${copr_name/\//_}"
    )
    
    for pattern in "${patterns[@]}"; do
        if repo_exists "$pattern"; then
            return 0
        fi
    done
    
    # Also check if any COPR repo files contain this COPR name
    if ls /etc/yum.repos.d/*copr* 2>/dev/null | xargs grep -l "$copr_name" &>/dev/null; then
        return 0
    fi
    
    # Check if DNF recognizes it as an enabled repository
    if dnf repolist --enabled 2>/dev/null | grep -q "$copr_name"; then
        return 0
    fi
    
    return 1
}

# Install dnf-plugins-core if needed
ensure_dnf_plugins() {
    log_info "Ensuring dnf-plugins-core is installed..."
    
    if dnf list installed dnf-plugins-core &>/dev/null; then
        log_success "dnf-plugins-core is already installed"
        return 0
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would install dnf-plugins-core"
        return 0
    fi
    
    log_info "Installing dnf-plugins-core..."
    if sudo dnf install -y dnf-plugins-core; then
        log_success "dnf-plugins-core installed successfully"
    else
        log_error "Failed to install dnf-plugins-core"
        return 1
    fi
}

# Setup RPM Fusion repositories
setup_rpm_fusion() {
    log_section "Setting up RPM Fusion Repositories"
    
    local fedora_version
    fedora_version=$(rpm -E %fedora)
    
    # RPM Fusion Free
    log_info "Setting up RPM Fusion Free repository..."
    if repo_exists "rpmfusion-free-release"; then
        log_success "RPM Fusion Free repository already exists"
    else
        if [[ "$DRY_RUN" == "true" ]]; then
            log_info "[DRY RUN] Would install RPM Fusion Free repository"
        else
            local rpm_fusion_free_url="https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${fedora_version}.noarch.rpm"
            log_info "Installing RPM Fusion Free from: $rpm_fusion_free_url"
            
            if sudo dnf install -y "$rpm_fusion_free_url"; then
                log_success "RPM Fusion Free repository installed"
            else
                log_error "Failed to install RPM Fusion Free repository"
                return 1
            fi
        fi
    fi
    
    # RPM Fusion Non-Free
    log_info "Setting up RPM Fusion Non-Free repository..."
    if repo_exists "rpmfusion-nonfree-release"; then
        log_success "RPM Fusion Non-Free repository already exists"
    else
        if [[ "$DRY_RUN" == "true" ]]; then
            log_info "[DRY RUN] Would install RPM Fusion Non-Free repository"
        else
            local rpm_fusion_nonfree_url="https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${fedora_version}.noarch.rpm"
            log_info "Installing RPM Fusion Non-Free from: $rpm_fusion_nonfree_url"
            
            if sudo dnf install -y "$rpm_fusion_nonfree_url"; then
                log_success "RPM Fusion Non-Free repository installed"
            else
                log_error "Failed to install RPM Fusion Non-Free repository"
                return 1
            fi
        fi
    fi
}

# Setup Hyprland COPR repository
setup_hyprland_copr() {
    log_section "Setting up Hyprland COPR Repository"
    
    if copr_exists "solopasha:hyprland"; then
        log_success "solopasha/hyprland COPR already enabled"
        return 0
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would enable solopasha/hyprland COPR"
        return 0
    fi
    
    log_info "Enabling solopasha/hyprland COPR repository..."
    set +e  # Don't exit on error
    
    if sudo dnf copr enable -y solopasha/hyprland; then
        log_success "solopasha/hyprland COPR enabled successfully"
        
        # Verify it was actually added with multiple patterns
        if ls /etc/yum.repos.d/*copr*hyprland* &>/dev/null || \
           ls /etc/yum.repos.d/*solopasha* &>/dev/null || \
           ls /etc/yum.repos.d/_copr* &>/dev/null | grep -q hyprland; then
            log_success "COPR repository file created successfully"
        else
            log_warning "COPR enabled but no repository file found"
            log_info "Checking all COPR-related files:"
            ls -la /etc/yum.repos.d/ | grep -i copr || log_info "No COPR files found"
        fi
        
        # Also verify the COPR is in the enabled repositories list
        if dnf repolist --enabled | grep -q "copr.*hyprland\|hyprland.*copr"; then
            log_success "COPR repository is enabled in DNF"
        else
            log_warning "COPR repository not found in enabled repositories"
            log_info "Enabled repositories containing 'copr':"
            dnf repolist --enabled | grep -i copr || log_info "No COPR repositories found in enabled list"
        fi
    else
        local exit_code=$?
        log_error "Failed to enable solopasha/hyprland COPR (exit code: $exit_code)"
        log_warning "Many Hyprland ecosystem packages will be unavailable"
        log_warning "You can try enabling it manually later:"
        log_warning "  sudo dnf copr enable solopasha/hyprland"
        log_warning "Or check if the COPR exists:"
        log_warning "  sudo dnf copr search hyprland"
    fi
    
    set -e
}

# Setup additional useful COPR repositories
setup_additional_coprs() {
    log_section "Setting up Additional COPR Repositories"
    
    local additional_coprs=(
        "alternateved/eza:Modern ls replacement"
    )
    
    for copr_info in "${additional_coprs[@]}"; do
        IFS=':' read -r copr_name description <<< "$copr_info"
        
        log_info "Setting up $copr_name COPR ($description)..."
        
        if copr_exists "$copr_name"; then
            log_success "$copr_name COPR already enabled"
            continue
        fi
        
        if [[ "$DRY_RUN" == "true" ]]; then
            log_info "[DRY RUN] Would enable $copr_name COPR"
            continue
        fi
        
        set +e
        if sudo dnf copr enable -y "$copr_name"; then
            log_success "$copr_name COPR enabled successfully"
        else
            log_warning "Failed to enable $copr_name COPR - continuing anyway"
        fi
        set -e
    done
}

# Setup Flathub repository
setup_flathub() {
    log_section "Setting up Flathub Repository"
    
    # First ensure flatpak is installed
    if ! command -v flatpak &>/dev/null; then
        log_info "Installing flatpak..."
        if [[ "$DRY_RUN" == "true" ]]; then
            log_info "[DRY RUN] Would install flatpak"
        else
            if sudo dnf install -y flatpak; then
                log_success "Flatpak installed successfully"
                # Refresh command hash
                hash -r
            else
                log_error "Failed to install flatpak"
                return 1
            fi
        fi
    else
        log_success "Flatpak is already available"
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would setup Flathub repository"
        return 0
    fi
    
    # Check if Flathub is already configured
    if flatpak remote-list --user 2>/dev/null | grep -q flathub; then
        log_success "Flathub repository already configured (user)"
        return 0
    elif flatpak remote-list --system 2>/dev/null | grep -q flathub; then
        log_success "Flathub repository already configured (system)"
        return 0
    fi
    
    log_info "Adding Flathub repository..."
    set +e
    
    # Try user installation first
    if flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo; then
        log_success "Flathub repository added (user)"
    elif sudo flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo; then
        log_success "Flathub repository added (system)"
    else
        log_warning "Failed to add Flathub repository"
        log_warning "Flatpak applications may not be available"
    fi
    
    set -e
}

# Update repository caches
update_caches() {
    log_section "Updating Repository Caches"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would update DNF cache"
        return 0
    fi
    
    log_info "Updating DNF repository cache..."
    if sudo dnf makecache; then
        log_success "DNF cache updated successfully"
    else
        log_warning "Failed to update DNF cache - continuing anyway"
    fi
}

# Verify repository setup
verify_repositories() {
    log_section "Verifying Repository Setup"
    
    local repos_to_check=(
        "rpmfusion-free-release:RPM Fusion Free"
        "rpmfusion-nonfree-release:RPM Fusion Non-Free"
    )
    
    for repo_info in "${repos_to_check[@]}"; do
        IFS=':' read -r repo_name description <<< "$repo_info"
        
        if repo_exists "$repo_name"; then
            log_success "$description repository is available"
        else
            log_warning "$description repository not found"
        fi
    done
    
    # Check COPR repositories
    if copr_exists "solopasha/hyprland"; then
        log_success "Hyprland COPR repository is available"
    else
        log_warning "Hyprland COPR repository not found"
        log_info "This will limit the availability of advanced Hyprland packages"
    fi
    
    if copr_exists "alternateved/eza"; then
        log_success "eza COPR repository is available"
    else
        log_warning "eza COPR repository not found"
    fi
    
    # Check Flathub
    if command -v flatpak &>/dev/null; then
        if flatpak remote-list 2>/dev/null | grep -q flathub; then
            log_success "Flathub repository is available"
        else
            log_warning "Flathub repository not configured"
        fi
    else
        log_warning "Flatpak not available"
    fi
}

# Main execution
main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Repository Setup"
    log_info "Configuring additional repositories for Hyprland setup"
    log_info "Log file: $LOG_FILE"
    
    ensure_dnf_plugins
    setup_rpm_fusion
    setup_hyprland_copr
    setup_additional_coprs
    setup_flathub
    update_caches
    verify_repositories
    
    echo ""
    log_success "Repository setup completed successfully!"
    log_info "All necessary repositories are now configured"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

# Run main function
main "$@"