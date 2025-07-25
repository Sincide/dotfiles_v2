#!/bin/bash

# Fedora Manual Installations Script
# Handles installations that can't be done through DNF

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-manual-installs_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora manual installations - $(date)" >> "$LOG_FILE"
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
Fedora Manual Installations Script

This script handles installations that require manual setup or aren't available in repositories.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

EOF
}

# Install zellij via cargo
install_zellij() {
    log_section "Installing Zellij Terminal Multiplexer"
    
    if command -v zellij &>/dev/null; then
        log_success "Zellij is already installed."
        return 0
    fi
    
    if ! command -v cargo &>/dev/null; then
        log_warning "cargo command not found. Skipping zellij installation."
        log_info "To install zellij, first install Rust/Cargo via 04-fedora-development-packages.sh"
        return 1
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would install zellij via cargo."
        return 0
    fi
    
    log_info "Installing zellij via cargo (this may take several minutes)..."
    if cargo install --locked zellij; then
        log_success "Zellij installed successfully via cargo."
        # Ensure cargo bin is in PATH for the current session
        export PATH="$HOME/.cargo/bin:$PATH"
    else
        log_error "Failed to install zellij via cargo."
        return 1
    fi
}

# Verify manual installations
verify_installations() {
    log_section "Verifying Manual Installations"
    
    if command -v zellij &>/dev/null; then
        log_success "Zellij is available."
    else
        log_warning "Zellij is not available."
    fi
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Manual Installations"
    log_info "Log file: $LOG_FILE"
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will install tools that require manual setup (e.g., from cargo)."
        read -p "Continue with manual installations? (Y/n): " -r
        echo
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            log_info "Installation cancelled by user."
            exit 0
        fi
    fi
    
    install_zellij
    
    [[ "$DRY_RUN" == "false" ]] && verify_installations
    
    echo ""
    log_success "🔧 Manual installations finished!"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made."
    fi
}

main "$@"
