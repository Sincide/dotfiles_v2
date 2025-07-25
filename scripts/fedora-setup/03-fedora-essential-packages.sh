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
Fedora Essential Packages Installation Script

This script installs core system packages needed for Hyprland desktop environment.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be installed without installing
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Package categories installed:
    • Base system tools (git, curl, wget, etc.)
    • Wayland and display infrastructure
    • Audio system (PipeWire)
    • Fonts and text rendering
    • File management
    • System monitoring and control
    • Basic Hyprland ecosystem

EOF
}

# Install packages with progress indication
install_packages() {
    local category="$1"
    shift
    local packages=("$@")
    
    if [[ ${#packages[@]} -eq 0 ]]; then
        log_warning "No packages to install for $category"
        return 0
    fi
    
    log_section "Installing $category Packages (${#packages[@]} packages)"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would install:"
        for pkg in "${packages[@]}"; do
            echo "  • $pkg"
        done
        return 0
    fi
    
    local failed_packages=()
    local installed_count=0
    
    # Try batch installation first
    log_info "Installing $category packages (${#packages[@]} packages - this may take several minutes)..."
    echo "📦 Packages: ${packages[*]:0:5}$([ ${#packages[@]} -gt 5 ] && echo ' ...')" 
    
    set +e
    local batch_result
    if sudo dnf install -y "${packages[@]}"; then
        batch_result=0
        installed_count=${#packages[@]}
        log_success "$category: All $installed_count packages installed successfully"
        set -e
        return 0
    else
        batch_result=$?
        log_warning "Batch installation failed, trying individual packages..."
    fi
    set -e
    
    # Individual package installation
    for package in "${packages[@]}"; do
        [[ -z "$package" ]] && continue
        
        log_info "Installing: $package"
        
        # Check if already installed
        if dnf list installed "$package" &>/dev/null; then
            log_success "$package is already installed"
            installed_count=$((installed_count + 1))
            continue
        fi
        
        # Install individual package
        set +e
        echo -n "  → $package... "
        if sudo dnf install -y "$package" >/dev/null 2>&1; then
            echo -e "${GREEN}✓${NC}"
            installed_count=$((installed_count + 1))
        else
            echo -e "${RED}✗ FAILED${NC}"
            failed_packages+=("$package")
        fi
        set -e
    done
    
    echo
    log_success "$category: $installed_count/${#packages[@]} packages processed"
    
    if [[ ${#failed_packages[@]} -gt 0 ]]; then
        log_warning "Failed packages in $category:"
        for pkg in "${failed_packages[@]}"; do
            echo -e "  ${RED}✗ $pkg${NC}"
        done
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
        
        # Network and system utilities
        "NetworkManager"
        "network-manager-applet"
        "bluez"
        "bluez-tools"
        "openssh"
        "rsync"
        
        # Audio - PipeWire stack
        "pipewire"
        "pipewire-alsa"
        "pipewire-pulse"
        "pipewire-jack-audio-connection-kit"
        "wireplumber"
        "pavucontrol"
        "pulseaudio-utils"
        
        # Wayland core
        "wayland-devel"
        "wayland-protocols-devel"
        "xorg-x11-server-Xwayland"
        
        # X11 utilities
        "xwininfo"
        "xdpyinfo"
        "xlsclients"
        "xprop"
        
        # Qt Wayland support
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
        "cinnamon-desktop"
        "tumbler"
        "file-roller"
        
        # Text editors
        "nano"
        "vim"
        "micro"
        
        # System monitoring
        "lm_sensors"
        "acpid"
        "upower"
        
        # Media control
        "pamixer"
        "playerctl"
        
        # Brightness control
        "brightnessctl"
        
        # Notifications
        "libnotify"
        
        # Archive support
        "p7zip"
        "p7zip-plugins"
        "unrar"
    )
    
    printf '%s\n' "${packages[@]}"
}

# Show installation summary
show_summary() {
    log_section "Essential Packages Installation Summary"
    
    local total_packages
    total_packages=$(get_essential_packages | wc -l)
    
    log_info "Total essential packages to install: $total_packages"
    log_info ""
    log_info "This will install:"
    log_info "  • Base system and development tools"
    log_info "  • Complete Wayland/Hyprland ecosystem"
    log_info "  • PipeWire audio system"
    log_info "  • Essential fonts and file management"
    log_info "  • System monitoring and control utilities"
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        read -p "Continue with essential packages installation? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Installation cancelled by user"
            exit 0
        fi
    fi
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
    )
    
    local missing_commands=()
    
    for cmd in "${essential_commands[@]}"; do
        if command -v "$cmd" >/dev/null 2>&1; then
            log_success "$cmd is available"
        else
            log_error "$cmd is not available"
            missing_commands+=("$cmd")
        fi
    done
    
    if [[ ${#missing_commands[@]} -eq 0 ]]; then
        log_success "All essential commands are available"
        return 0
    else
        log_error "Missing essential commands: ${missing_commands[*]}"
        return 1
    fi
}

# Main execution
main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Essential Packages Installation"
    log_info "Installing core system packages for Hyprland desktop"
    log_info "Log file: $LOG_FILE"
    
    show_summary
    
    # Get and install essential packages
    local essential_packages
    readarray -t essential_packages < <(get_essential_packages)
    
    if install_packages "Essential" "${essential_packages[@]}"; then
        log_success "Essential packages installation completed successfully"
        
        if [[ "$DRY_RUN" == "false" ]]; then
            verify_installations
        fi
    else
        log_error "Essential packages installation had failures"
        log_warning "Some features may not work properly"
        return 1
    fi
    
    echo ""
    log_success "🎉 Essential packages installation completed!"
    log_info "Your system now has the core components for Hyprland desktop"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no packages were installed"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

# Run main function
main "$@"