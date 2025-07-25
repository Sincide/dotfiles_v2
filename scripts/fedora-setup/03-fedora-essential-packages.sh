#!/bin/bash

# Fedora Essential Packages Installation Script
# Core system packages needed for Hyprland desktop

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-essential-packages_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora essential packages installation - $(date)" >> "$LOG_FILE"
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
Fedora Essential Packages Installation Script

This script installs core system packages needed for Hyprland desktop environment.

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
    }
    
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
        
        set +e
        sudo dnf install -y "$package" >> "$LOG_FILE" 2>&1
        local exit_code=$?
        set -e

        if [[ $exit_code -eq 0 ]]; then
            log_success "Successfully installed $package."
            installed_count=$((installed_count + 1))
        else
            log_error "Failed to install $package (exit code: $exit_code). See log for details."
            failed_packages+=("$package")
        fi
    done
    
    log_info "$category installation summary: $installed_count/$total_count packages installed."
    
    if [[ ${#failed_packages[@]} -gt 0 ]]; then
        log_error "The following packages in $category failed to install:"
        printf '  • %s\n' "${failed_packages[@]}"
        return 1
    fi
    
    return 0
}

# Get essential system packages
get_essential_packages() {
    local packages=(
        # Base system tools
        "@development-tools"
        "dnf-plugins-core"
        "git"
        "curl"
        "wget"
        "unzip"
        "tree"
        "htop"
        "btop"
        "fastfetch"
        "gum"
        "bc"
        "rsync"
        
        # Network and system utilities
        "NetworkManager"
        "network-manager-applet"
        "bluez"
        "bluez-tools"
        "openssh"
        
        # Audio - PipeWire stack
        "pipewire"
        "pipewire-alsa"
        "pipewire-pulse"
        "pipewire-jack-audio-connection-kit"
        "wireplumber"
        "pavucontrol"
        "pulseaudio-utils"
        
        # Wayland core & X11 compatibility
        "wayland-devel"
        "wayland-protocols-devel"
        "xorg-x11-server-Xwayland"
        "xwininfo"
        "xdpyinfo"
        "xlsclients"
        "xprop"
        "qt5-qtwayland"
        "qt6-qtwayland"
        
        # Core Hyprland ecosystem
        "hyprland"
        "waybar"
        "dunst"
        "fuzzel"
        "grim"
        "slurp"
        "swappy"
        "wl-clipboard"
        
        # Fonts
        "jetbrains-mono-fonts"
        "google-noto-fonts-common"
        "google-noto-emoji-fonts"
        "liberation-fonts"
        "dejavu-fonts-all"
        
        # File management
        "ranger"
        "nemo"
        "nemo-fileroller"
        "tumbler"
        "file-roller"
        
        # Text editors
        "nano"
        "vim"
        "micro"
        
        # System monitoring & control
        "lm_sensors"
        "acpid"
        "upower"
        "pamixer"
        "playerctl"
        "brightnessctl"
        "libnotify"
        
        # Archive support
        "p7zip"
        "p7zip-plugins"
        "unrar"
    )
    
    printf '%s\n' "${packages[@]}"
}

# Verify essential installations
verify_installations() {
    log_section "Verifying Essential Installations"
    
    local essential_commands=(
        "hyprland"
        "waybar"
        "fuzzel"
        "grim"
        "pipewire"
        "nemo"
    )
    
    local all_found=true
    for cmd in "${essential_commands[@]}"; do
        if command -v "$cmd" >/dev/null 2>&1; then
            log_success "$cmd is available."
        else
            log_error "$cmd is NOT available after installation."
            all_found=false
        fi
    done
    
    if ! $all_found; then
        log_error "One or more essential commands are missing. Please check the log."
        return 1
    fi
    return 0
}

# Main execution
main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Essential Packages Installation"
    log_info "Log file: $LOG_FILE"
    
    local essential_packages
    readarray -t essential_packages < <(get_essential_packages)

    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will install ${#essential_packages[@]} essential packages."
        read -p "Continue with installation? (Y/n): " -r
        echo
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            log_info "Installation cancelled by user."
            exit 0
        fi
    
    if install_packages "Essential" "${essential_packages[@]}"; then
        log_success "Essential packages installation process completed."
    else
        log_error "Essential packages installation failed. Please check the log file: $LOG_FILE"
        return 1
    }
    
    [[ "$DRY_RUN" == "false" ]] && verify_installations
    
    echo ""
    log_success "🎉 Essential packages installation finished!"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no packages were installed."
    fi
}

main "$@"
