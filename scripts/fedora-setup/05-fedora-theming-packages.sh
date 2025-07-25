#!/bin/bash

# Fedora Theming Packages Installation Script
# GTK themes, icon themes, fonts, and customization tools

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-theming-packages_$(date +%Y%m%d_%H%M%S).log"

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

# Initialize logging and functions (same as other scripts)
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting Fedora theming packages installation - $(date)" >> "$LOG_FILE"
    echo "[LOG] Script: $SCRIPT_NAME" >> "$LOG_FILE"
}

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
Fedora Theming Packages Installation Script

This script installs themes, icons, fonts, and customization tools.

Usage: $0 [OPTIONS]

Package categories:
    • Image processing tools
    • Icon themes  
    • GTK themes
    • Cursor themes
    • Font management and additional fonts
    • Terminal theming tools
    • Screenshot and recording tools
    • Theme configuration utilities

EOF
}

install_packages() {
    local category="$1"
    shift
    local packages=("$@")
    
    [[ ${#packages[@]} -eq 0 ]] && { log_warning "No packages for $category"; return 0; }
    
    log_section "Installing $category Packages (${#packages[@]} packages)"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would install:"
        printf '  • %s\n' "${packages[@]}"
        return 0
    fi
    
    local failed_packages=()
    local installed_count=0
    
    log_info "Installing $category packages..."
    echo "📦 Packages: ${packages[*]:0:5}$([ ${#packages[@]} -gt 5 ] && echo ' ...')" 
    
    set +e
    if sudo dnf install -y "${packages[@]}"; then
        installed_count=${#packages[@]}
        log_success "$category: All $installed_count packages installed successfully"
        set -e
        return 0
    else
        log_warning "Batch installation failed, trying individual packages..."
    fi
    set -e
    
    for package in "${packages[@]}"; do
        [[ -z "$package" ]] && continue
        
        if dnf list installed "$package" &>/dev/null; then
            installed_count=$((installed_count + 1))
            continue
        fi
        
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

get_theming_packages() {
    local packages=(
        # Image tools
        "ImageMagick"
        "feh"
        
        # Icon themes
        "papirus-icon-theme"
        
        # GTK themes
        "arc-theme"
        "materia-gtk-theme"
        "adw-gtk3-theme"
        
        # Cursor themes
        "adwaita-cursor-theme"
        
        # Font management
        "fontconfig"
        
        # Additional fonts
        "fira-code-fonts"
        "fontawesome-fonts"
        "google-roboto-fonts"
        "rsms-inter-fonts"
        "cascadia-code-fonts"
        
        # Terminal theming
        "lolcat"
        "figlet"
        "cowsay"
        
        # Screenshot and recording
        "peek"
        
        # Theme tools
        "qt5ct"
        "qt6ct"
        
        # Audio visualizer
        "cava"
    )
    
    printf '%s\n' "${packages[@]}"
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Theming Packages Installation"
    log_info "Installing themes, fonts, and customization tools"
    log_info "Log file: $LOG_FILE"
    
    local theming_packages
    readarray -t theming_packages < <(get_theming_packages)
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will install ${#theming_packages[@]} theming packages"
        read -p "Continue with theming packages installation? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Installation cancelled by user"
            exit 0
        fi
    fi
    
    install_packages "Theming" "${theming_packages[@]}"
    
    echo ""
    log_success "🎨 Theming packages installation completed!"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no packages were installed"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"