#!/bin/bash

# Prerequisites Installation Script for Fedora
# Author: Martin's Dotfiles - Modular Version
# Description: Install prerequisites for dotfiles installation on Fedora

set -euo pipefail

# Configuration
readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/prerequisites-fedora_$(date +%Y%m%d_%H%M%S).log"

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[0;33m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m' # No Color

# Flags
SKIP_CONFIRMATION=false

# Initialize logging
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting prerequisites installation for Fedora - $(date)" >> "$LOG_FILE"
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

# System checks
check_system() {
    log_info "Performing system validation..."
    
    # Check Fedora
    if [[ ! -f /etc/fedora-release ]]; then
        log_error "Not running on Fedora"
        exit 1
    fi
    log_success "Running on Fedora"
    
    # Check not running as root
    if [[ $EUID -eq 0 ]]; then
        log_error "Do not run as root"
        exit 1
    fi
    log_success "Running as regular user"
    
    # Check internet connection
    if ! ping -c 1 fedoraproject.org &>/dev/null; then
        log_error "No internet connection"
        exit 1
    fi
    log_success "Internet connection available"
    
    # Check sudo access
    if ! sudo -v &>/dev/null; then
        log_error "No sudo access"
        exit 1
    fi
    log_success "Sudo access available"
}

# Install prerequisites
install_prereqs() {
    log_info "Installing prerequisites..."
    
    local packages_to_install=()
    
    # Check for git
    if ! command -v git &>/dev/null; then
        packages_to_install+=(git)
    else
        log_success "git already installed"
    fi
    
    # Check for curl
    if ! command -v curl &>/dev/null; then
        packages_to_install+=(curl)
    else
        log_success "curl already installed"
    fi
    
    # Check for wget
    if ! command -v wget &>/dev/null; then
        packages_to_install+=(wget)
    else
        log_success "wget already installed"
    fi
    
    if [[ ${#packages_to_install[@]} -gt 0 ]]; then
        log_info "Installing: ${packages_to_install[*]}"
        sudo dnf install -y "${packages_to_install[@]}"
        log_success "Prerequisites installed successfully"
    else
        log_info "All prerequisites are already installed."
    fi
}

# Show usage
show_usage() {
    cat << EOF
Usage: $SCRIPT_NAME [OPTIONS]

Prerequisites installation script for dotfiles setup on Fedora.

OPTIONS:
    -h, --help          Show this help message
    -y, --yes           Skip confirmation prompts (for automation)

DESCRIPTION:
    This script installs the prerequisites needed for the modular dotfiles
    installation system on Fedora:
    - System validation (Fedora, user privileges, internet)
    - Basic tools (git, curl, wget)

EXAMPLES:
    $SCRIPT_NAME                    # Install prerequisites with defaults

EOF
}

# Parse command line arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_usage
                exit 0
                ;;
            -y|--yes)
                SKIP_CONFIRMATION=true
                shift
                ;;
            *)
                log_error "Unknown option: $1"
                show_usage
                exit 1
                ;;
        esac
    done
}

# Main function
main() {
    parse_args "$@"
    init_logging
    
    echo "=== Prerequisites Installation for Fedora ==="
    echo "Log file: $LOG_FILE"
    echo "Dotfiles directory: $DOTFILES_DIR"
    echo
    
    check_system
    install_prereqs
    
    echo
    log_success "Prerequisites installation for Fedora completed successfully!"
    echo "Log file: $LOG_FILE"
}

# Run main function
main "$@"
