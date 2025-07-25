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

# Initialize logging
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting Fedora flatpak apps installation - $(date)" >> "$LOG_FILE"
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
Fedora Flatpak Applications Installation Script

This script installs applications from Flathub using Flatpak.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be installed without installing
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

EOF
}

# Ensure Flatpak is ready for use
ensure_flatpak_ready() {
    log_section "Ensuring Flatpak is Ready"
    
    if ! command -v flatpak &>/dev/null; then
        log_error "Flatpak command not found. Please run 02-fedora-repositories.sh first."
        exit 1
    fi
    
    if ! flatpak remote-list 2>/dev/null | grep -q flathub; then
        log_error "Flathub remote not configured. Please run 02-fedora-repositories.sh first."
        exit 1
    fi
    
    log_success "Flatpak and Flathub are configured."
}

# Install Flatpak applications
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
        log_info "[DRY RUN] Would install the following Flatpak applications:"
        printf '  • %s\n' "${flatpaks[@]}"
        return 0
    fi
    
    local failed_apps=()
    local installed_count=0
    local total_count=${#flatpaks[@]}

    for app in "${flatpaks[@]}"; do
        log_info "[${installed_count}/${total_count}] Installing: $app"
        
        # Check if already installed
        if flatpak list --app --columns=application | grep -q "^$app$"; then
            log_success "$app is already installed."
            installed_count=$((installed_count + 1))
            continue
        fi

        # Attempt user installation first, fallback to system
        set +e # Temporarily disable exit on error to capture flatpak's output
        flatpak install --user -y flathub "$app" >> "$LOG_FILE" 2>&1 # Redirect stdout and stderr to log
        local flatpak_exit_code=$?
        set -e # Re-enable exit on error

        if [[ $flatpak_exit_code -ne 0 ]]; then
            log_warning "User installation failed, trying system-wide installation..."
            set +e # Temporarily disable exit on error
            sudo flatpak install --system -y flathub "$app" >> "$LOG_FILE" 2>&1 # Redirect stdout and stderr to log
            flatpak_exit_code=$?
            set -e # Re-enable exit on error
        fi

        if [[ $flatpak_exit_code -eq 0 ]]; then
            # Verify the installation explicitly
            if flatpak list --app --columns=application | grep -q "^$app$"; then
                log_success "Successfully installed and verified $app."
                installed_count=$((installed_count + 1))
            else
                log_error "Installation of $app failed (verification failed). See log for details."
                failed_apps+=("$app")
            fi
        else
            log_error "Installation of $app failed (flatpak exit code: $flatpak_exit_code). See log for details."
            failed_apps+=("$app")
        fi
    done

    log_info "Flatpak installation summary: $installed_count/$total_count applications installed."

    if [[ ${#failed_apps[@]} -gt 0 ]]; then
        log_error "The following Flatpak applications failed to install:"
        printf '  • %s\n' "${failed_apps[@]}"
        return 1
    fi
    
    return 0
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Flatpak Applications Installation"
    log_info "Log file: $LOG_FILE"
    
    ensure_flatpak_ready
    
    local flatpak_apps_to_install=(
        "com.discordapp.Discord"
        "org.signal.Signal"
        "com.bitwarden.desktop"
        "net.filebot.FileBot"
        "com.brave.Browser"
    )

    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will install ${#flatpak_apps_to_install[@]} Flatpak applications from Flathub."
        read -p "Continue with installation? (Y/n): " -r
        echo
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            log_info "Installation cancelled by user."
            exit 0
        fi
    fi
    
    install_flatpaks "${flatpak_apps_to_install[@]}"
    
    echo ""
    log_success "📱 Flatpak applications installation finished!"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no applications were installed."
    fi
}

main "$@"
