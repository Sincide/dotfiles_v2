#!/bin/bash

# Fedora Optional Packages Installation Script

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-optional-packages_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora optional packages installation - $(date)" >> "$LOG_FILE"
    echo "[LOG] Script: $SCRIPT_NAME" >> "$LOG_FILE"
}

# Logging functions
log_info() { local msg="[INFO] $1"; echo -e "${BLUE}$msg${NC}"; echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"; }
log_success() { local msg="[SUCCESS] $1"; echo -e "${GREEN}✓ $msg${NC}"; echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"; }
log_error() { local msg="[ERROR] $1"; echo -e "${RED}✗ $msg${NC}" >&2; echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"; }
log_warning() { local msg="[WARNING] $1"; echo -e "${YELLOW}⚠ $msg${NC}"; echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"; }
log_section() { local msg="$1"; echo -e "${CYAN}=== $msg ===${NC}"; echo "$(date +'%Y-%m-%d %H:%M:%S') [SECTION] $msg" >> "$LOG_FILE"; }

# Parse command line arguments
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
Fedora Optional Packages Installation Script

This script installs optional applications and utilities.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be installed without installing
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

EOF
}

# Robust package installation function
install_packages() {
    local category="$1"
    shift
    local packages_to_install=("$@")
    
    if [[ ${#packages_to_install[@]} -eq 0 ]]; then
        log_warning "No packages to install for $category."
        return 0
    fi
    
    log_section "Installing $category Packages (${#packages_to_install[@]} packages)"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would install the following packages:"
        printf '  • %s\n' "${packages_to_install[@]}"
        return 0
    fi
    
    local failed_packages=()
    local installed_count=0
    local total_count=${#packages_to_install[@]}

    for package in "${packages_to_install[@]}"; do
        [[ -z "$package" ]] && continue
        
        log_info "[${installed_count}/${total_count}] Installing: $package"
        
        if dnf list installed "$package" &>/dev/null; then
            log_success "$package is already installed."
            installed_count=$((installed_count + 1))
            continue
        fi
        
        # Attempt to install the package
        set +e # Temporarily disable exit on error to capture dnf's output
        sudo dnf install -y "$package" >> "$LOG_FILE" 2>&1 # Redirect stdout and stderr to log
        local dnf_exit_code=$?
        set -e # Re-enable exit on error

        if [[ $dnf_exit_code -eq 0 ]]; then
            # Verify the installation explicitly
            if dnf list installed "$package" &>/dev/null; then
                log_success "Successfully installed and verified $package."
                installed_count=$((installed_count + 1))
            else
                log_error "Installation of $package failed (verification failed). See log for details."
                failed_packages+=("$package")
            fi
        else
            log_error "Installation of $package failed (dnf exit code: $dnf_exit_code). See log for details."
            failed_packages+=("$package")
        fi
    done
    
    log_info "$category installation summary: $installed_count/$total_count packages installed."
    
    if [[ ${#failed_packages[@]} -gt 0 ]]; then
        log_warning "The following packages in $category failed to install:"
        printf '  • %s\n' "${failed_packages[@]}"
        return 1
    fi
    
    return 0
}

get_optional_packages() {
    local packages=(
        # Communication
        "telegram-desktop"
        
        # Cloud storage
        "rclone"
        
        # Virtualization
        "qemu"
        "virt-manager"
        
        # Network utilities
        "putty"
        "filezilla"
        "remmina"
        
        # System information
        "cpu-x"
        
        # Backup & Disk tools
        "gnome-disk-utility"
    )
    
    printf '%s\n' "${packages[@]}"
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Optional Packages Installation"
    log_info "Log file: $LOG_FILE"
    
    local optional_packages
    readarray -t optional_packages < <(get_optional_packages)
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will install ${#optional_packages[@]} optional packages."
        read -p "Continue with installation? (Y/n): " -r
        echo
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            log_info "Installation cancelled by user."
            exit 0
        fi
    fi
    
    install_packages "Optional" "${optional_packages[@]}"
    
    echo ""
    log_success "📦 Optional packages installation finished!"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no packages were installed."
    fi
}

main "$@"
