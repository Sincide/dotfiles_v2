#!/bin/bash

# RPM Fusion Repository Setup Script for Fedora
# Author: Martin's Dotfiles - Modular Version
# Description: Setup RPM Fusion repository for additional packages

set -euo pipefail

# Configuration
readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/rpm-fusion-fedora_$(date +%Y%m%d_%H%M%S).log"

# Colors
readonly RED='
[0;31m'
readonly GREEN='
[0;32m'
readonly YELLOW='
[0;33m'
readonly BLUE='
[0;34m'
readonly NC='
[0m' # No Color

# Flags
FORCE_SETUP=false
SKIP_CONFIRMATION=false

# Initialize logging
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting RPM Fusion setup for Fedora - $(date)" >> "$LOG_FILE"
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

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if running on Fedora
    if [[ ! -f /etc/fedora-release ]]; then
        log_error "Not running on Fedora"
        exit 1
    fi
    
    # Check if dnf is working
    if ! command -v dnf &>/dev/null; then
        log_error "dnf not found"
        exit 1
    fi
    
    # Check sudo access
    if ! sudo -v &>/dev/null; then
        log_error "No sudo access"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Setup RPM Fusion repository
setup_rpm_fusion() {
    log_info "Setting up RPM Fusion repository..."
    log_info "🔄 RPM Fusion provides packages not available in the default Fedora repositories."
    
    # Step 1: Ask user confirmation (unless skipped)
    if [[ "$SKIP_CONFIRMATION" != "true" ]]; then
        echo
        read -p "Add RPM Fusion repository for additional packages? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Skipping RPM Fusion repository setup"
            return 0
        fi
    fi
    
    # Step 2: Install RPM Fusion free and nonfree repositories
    log_info "Installing RPM Fusion free and nonfree repositories..."
    if ! sudo dnf install -y \
        https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
        https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm; then
        log_error "Failed to install RPM Fusion repositories"
        return 1
    fi
    
    # Step 3: Sync package database
    log_info "Syncing package database..."
    if ! sudo dnf check-update; then
        log_warning "Failed to sync package database, but RPM Fusion should still work"
    fi
    
    log_success "RPM Fusion repository setup completed successfully"
    log_info "📦 Additional packages are now available for installation."
    
    return 0
}

# Show usage
show_usage() {
    cat << EOF
Usage: $SCRIPT_NAME [OPTIONS]

RPM Fusion repository setup script for Fedora.

OPTIONS:
    -h, --help          Show this help message
    -f, --force         Force setup even if already configured
    -y, --yes           Skip confirmation prompts

DESCRIPTION:
    This script sets up the RPM Fusion repository which provides packages
    not included in the default Fedora repositories.

EXAMPLES:
    $SCRIPT_NAME                    # Setup with confirmation
    $SCRIPT_NAME -y                 # Setup without confirmation
    $SCRIPT_NAME -f                 # Force setup even if exists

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
            -f|--force)
                FORCE_SETUP=true
                shift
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
    
    echo "=== RPM Fusion Repository Setup ==="
    echo "Log file: $LOG_FILE"
    echo "Dotfiles directory: $DOTFILES_DIR"
    echo
    
    check_prerequisites
    
    # Check if already configured and not forcing
    if dnf repolist | grep -q 'rpmfusion' && [[ "$FORCE_SETUP" != "true" ]]; then
        log_success "RPM Fusion is already configured"
        log_info "Use --force to reconfigure"
        exit 0
    fi
    
    if setup_rpm_fusion; then
        echo
        log_success "RPM Fusion setup completed successfully!"
    else
        echo
        log_error "RPM Fusion setup failed"
        exit 1
    fi
    
    echo "Log file: $LOG_FILE"
}

# Run main function
main "$@"
