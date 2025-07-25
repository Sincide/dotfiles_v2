#!/bin/bash

# Fedora COPR Packages Installation Script
# COPR-specific packages for enhanced Hyprland experience

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-copr-packages_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora COPR packages installation - $(date)" >> "$LOG_FILE"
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
Fedora COPR Packages Installation Script

This script installs packages from COPR repositories that enhance the Hyprland experience.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be installed without installing
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

COPR packages installed:
    • Advanced Hyprland utilities (hyprshot, hyprpicker, etc.)
    • Modern system tools (eza, matugen)
    • Theme and customization tools
    • Wallpaper and screenshot utilities

Note: This script will skip installation if COPR repositories are not available.

EOF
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
        if [[ -f "/etc/yum.repos.d/${pattern}.repo" ]]; then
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

# Install packages with error handling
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
    
    # Individual package installation for COPR packages (more reliable)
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
        log_info "This is normal for COPR packages - they may not be available for your Fedora version"
        return 1
    fi
    
    return 0
}

# Get Hyprland COPR packages
get_hyprland_copr_packages() {
    local packages=(
        # Hyprland ecosystem packages
        "hyprpolkitagent"   # Polkit authentication agent
        "swww"              # Wallpaper daemon
        "cliphist"          # Clipboard history manager
        "nwg-look"          # GTK theme configuration tool
        "matugen"           # Material Design theme generator
        "hyprpaper"         # Wallpaper utility
        "hyprpicker"        # Color picker
        "hyprshot"          # Screenshot utility
        "hypridle"          # Idle daemon
        "hyprlock"          # Screen locker
        "pyprland"          # Hyprland extensions
        "eww"               # Widget system
        "satty"             # Screenshot annotation
        "mpvpaper"          # Video wallpapers
        "waypaper"          # Wallpaper manager
    )
    
    printf '%s\n' "${packages[@]}"
}

# Get additional COPR packages
get_additional_copr_packages() {
    local packages=(
        # Modern system tools
        "eza"               # Modern ls replacement
    )
    
    printf '%s\n' "${packages[@]}"
}

# Check COPR availability
check_copr_availability() {
    log_section "Checking COPR Repository Availability"
    
    local copr_available=false
    
    # Check for Hyprland COPR
    if copr_exists "solopasha/hyprland"; then
        log_success "solopasha/hyprland COPR is available"
        copr_available=true
    else
        log_warning "solopasha/hyprland COPR is not available"
    fi
    
    # Check for additional COPRs
    if copr_exists "alternateved/eza"; then
        log_success "alternateved/eza COPR is available"
    else
        log_warning "alternateved/eza COPR is not available"
    fi
    
    if ! $copr_available; then
        log_warning "No COPR repositories are currently available"
        log_info "Attempting to enable COPR repositories automatically..."
        
        # Try to enable the main Hyprland COPR
        if ! copr_exists "solopasha/hyprland"; then
            log_info "Attempting to enable solopasha/hyprland COPR..."
            set +e
            if sudo dnf copr enable -y solopasha/hyprland; then
                log_success "solopasha/hyprland COPR enabled successfully"
                copr_available=true
            else
                log_warning "Failed to enable solopasha/hyprland COPR"
            fi
            set -e
        fi
        
        # If still no COPR available, provide diagnostic info and exit
        if ! $copr_available; then
            log_error "Unable to enable COPR repositories automatically"
            log_error "Please run 02-fedora-repositories.sh first to set up COPR repositories"
            log_info ""
            log_info "Diagnostic information:"
            log_info "Available repository files in /etc/yum.repos.d/:"
            ls -la /etc/yum.repos.d/ 2>/dev/null | head -10 || log_warning "Cannot access /etc/yum.repos.d/"
            log_info ""
            log_info "Enabled DNF repositories:"
            dnf repolist --enabled 2>/dev/null | head -10 || log_warning "Cannot list DNF repositories"
            log_info ""
            log_warning "To manually enable COPR repositories, run:"
            log_warning "  sudo dnf copr enable solopasha/hyprland"
            log_warning "  sudo dnf copr enable alternateved/eza"
            exit 1
        else
            log_success "COPR repositories are now available, continuing with installation"
        fi
    fi
    
    return 0
}

# Show installation summary
show_summary() {
    log_section "COPR Packages Installation Summary"
    
    local hyprland_packages
    local additional_packages
    hyprland_packages=$(get_hyprland_copr_packages | wc -l)
    additional_packages=$(get_additional_copr_packages | wc -l)
    
    log_info "Hyprland COPR packages: $hyprland_packages"
    log_info "Additional COPR packages: $additional_packages"
    log_info ""
    log_info "This will install advanced Hyprland tools and modern system utilities"
    log_info "Note: Some packages may not be available for your specific Fedora version"
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        read -p "Continue with COPR packages installation? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Installation cancelled by user"
            exit 0
        fi
    fi
}

# Install fallback packages for failed COPR packages
install_fallbacks() {
    log_section "Installing Fallback Packages"
    
    # For eza specifically, try the main COPR if it's not installed
    if ! command -v eza &>/dev/null; then
        log_info "eza not found, attempting fallback installation..."
        
        # Try to enable the eza COPR if not already enabled
        if ! copr_exists "alternateved/eza"; then
            log_info "Enabling alternateved/eza COPR..."
            set +e
            if sudo dnf copr enable -y alternateved/eza; then
                log_success "alternateved/eza COPR enabled"
                # Try to install eza
                if sudo dnf install -y eza; then
                    log_success "eza installed from COPR"
                else
                    log_warning "Failed to install eza from COPR"
                fi
            else
                log_warning "Failed to enable alternateved/eza COPR"
            fi
            set -e
        fi
    fi
    
    # For matugen, check if it's available
    if ! command -v matugen &>/dev/null; then
        log_warning "matugen not available - theming features will be limited"
        log_info "You can install it manually from: https://github.com/InioX/matugen"
    fi
}

# Verify important installations
verify_installations() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi
    
    log_section "Verifying COPR Package Installations"
    
    local important_commands=(
        "swww:Wallpaper daemon"
        "cliphist:Clipboard manager"
        "eza:Modern ls replacement"
        "matugen:Theme generator"
    )
    
    local available_count=0
    
    for cmd_info in "${important_commands[@]}"; do
        IFS=':' read -r cmd description <<< "$cmd_info"
        
        if command -v "$cmd" >/dev/null 2>&1; then
            log_success "$cmd ($description) is available"
            available_count=$((available_count + 1))
        else
            log_warning "$cmd ($description) is not available"
        fi
    done
    
    log_info "COPR packages available: $available_count/${#important_commands[@]}"
    
    if [[ $available_count -eq 0 ]]; then
        log_warning "No COPR packages were successfully installed"
        log_warning "The system will still work but with reduced functionality"
    fi
}

# Main execution
main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora COPR Packages Installation"
    log_info "Installing COPR-specific packages for enhanced Hyprland experience"
    log_info "Log file: $LOG_FILE"
    
    check_copr_availability
    show_summary
    
    local success_count=0
    local total_categories=0
    
    # Install Hyprland COPR packages
    if copr_exists "solopasha/hyprland"; then
        local hyprland_packages
        readarray -t hyprland_packages < <(get_hyprland_copr_packages)
        total_categories=$((total_categories + 1))
        
        if install_packages "Hyprland-COPR" "${hyprland_packages[@]}"; then
            success_count=$((success_count + 1))
        fi
    else
        log_warning "Skipping Hyprland COPR packages - repository not available"
    fi
    
    # Install additional COPR packages
    local additional_packages
    readarray -t additional_packages < <(get_additional_copr_packages)
    total_categories=$((total_categories + 1))
    
    if install_packages "Additional-COPR" "${additional_packages[@]}"; then
        success_count=$((success_count + 1))
    fi
    
    # Install fallback packages
    if [[ "$DRY_RUN" == "false" ]]; then
        install_fallbacks
        verify_installations
    fi
    
    echo ""
    if [[ $success_count -eq $total_categories ]]; then
        log_success "🎉 COPR packages installation completed successfully!"
    else
        log_warning "⚠️ COPR packages installation completed with some failures"
        log_info "This is normal - not all COPR packages are available for every Fedora version"
    fi
    
    log_info "Your Hyprland setup now has enhanced functionality"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no packages were installed"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

# Run main function
main "$@"