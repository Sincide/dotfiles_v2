#!/bin/bash

# Fedora Prerequisites Check Script
# Based on Arch setup/01-prerequisites.sh

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-prerequisites_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora prerequisites check - $(date)" >> "$LOG_FILE"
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
Fedora Prerequisites Check Script

This script verifies system requirements for Fedora Hyprland setup.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Checks performed:
    • Fedora Linux detection
    • Internet connectivity
    • Sudo access
    • DNF package manager
    • System update status
    • Available disk space
    • Memory requirements

EOF
}

# Check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        log_error "This script should not be run as root"
        exit 1
    fi
}

# Check if running on Fedora
check_fedora() {
    log_info "Checking if running on Fedora Linux..."
    
    if [[ ! -f /etc/fedora-release ]]; then
        log_error "Not running on Fedora Linux"
        log_error "This setup is specifically designed for Fedora"
        exit 1
    fi
    
    local fedora_version=$(rpm -E %fedora)
    local fedora_name=$(cat /etc/fedora-release)
    
    log_success "Detected: $fedora_name (Version $fedora_version)"
    
    # Check for supported versions
    if [[ $fedora_version -lt 39 ]]; then
        log_warning "Fedora version $fedora_version is quite old"
        log_warning "This setup is tested on Fedora 39+ - you may encounter issues"
    elif [[ $fedora_version -ge 42 ]]; then
        log_warning "Fedora version $fedora_version is very new"
        log_warning "Some packages may not be available yet"
    else
        log_success "Fedora version $fedora_version is supported"
    fi
}

# Check internet connectivity
check_internet() {
    log_info "Checking internet connectivity..."
    
    local test_services=(
        "https://fedoraproject.org|Fedora Project"
        "https://copr.fedorainfracloud.org|COPR Build Service"
        "https://flathub.org|Flathub"
    )
    
    local failed_urls=()
    
    for service_info in "${test_services[@]}"; do
        IFS='|' read -r url description <<< "$service_info"
        
        # Use curl with timeout for HTTP connectivity test
        if curl -s --connect-timeout 5 --max-time 10 "$url" >/dev/null 2>&1; then
            log_success "Can reach $description ($url)"
        elif command -v wget &>/dev/null && wget --timeout=5 --tries=1 -q --spider "$url" 2>/dev/null; then
            log_success "Can reach $description ($url) [via wget]"
        else
            # Fallback to ping for basic connectivity
            local hostname
            hostname=$(echo "$url" | sed 's|https\?://||' | cut -d'/' -f1 | cut -d':' -f1)
            if ping -c 1 -W 3 "$hostname" &>/dev/null; then
                log_warning "Can ping $hostname but HTTP connection failed"
                log_info "This may indicate firewall or service issues"
            else
                log_warning "Cannot reach $description ($url)"
                failed_urls+=("$url")
            fi
        fi
    done
    
    if [[ ${#failed_urls[@]} -gt 0 ]]; then
        log_warning "Some services are unreachable:"
        for failed_url in "${failed_urls[@]}"; do
            log_warning "  • $failed_url"
        done
        log_info ""
        log_info "This may cause issues with:"
        for failed_url in "${failed_urls[@]}"; do
            case "$failed_url" in
                *copr.fedorainfracloud.org*)
                    log_info "  • COPR packages (advanced Hyprland tools like matugen)"
                    ;;
                *flathub.org*)
                    log_info "  • Flatpak applications installation"
                    ;;
                *fedoraproject.org*)
                    log_info "  • Official Fedora package repositories"
                    ;;
            esac
        done
        log_info ""
        log_info "The installation will continue with fallbacks where needed"
    else
        log_success "All services are reachable - full package availability expected"
    fi
}

# Check sudo access
check_sudo() {
    log_info "Checking sudo access..."
    
    if ! sudo -v &>/dev/null; then
        log_error "No sudo access for current user"
        log_error "Please ensure your user is in the 'wheel' group"
        log_error "Run: sudo usermod -aG wheel $USER"
        exit 1
    fi
    
    log_success "Sudo access verified"
}

# Check DNF package manager
check_dnf() {
    log_info "Checking DNF package manager..."
    
    if ! command -v dnf &>/dev/null; then
        log_error "DNF package manager not found"
        log_error "This is unexpected on Fedora - something is wrong"
        exit 1
    fi
    
    log_success "DNF package manager available"
    
    # Check for dnf-plugins-core
    if ! dnf list installed dnf-plugins-core &>/dev/null; then
        log_warning "dnf-plugins-core not installed - will be installed during setup"
    else
        log_success "dnf-plugins-core is available"
    fi
}

# Check system updates
check_system_updates() {
    log_info "Checking system update status..."
    
    # Check if there are available updates
    local update_count
    update_count=$(dnf check-update --quiet 2>/dev/null | wc -l || echo "0")
    
    if [[ $update_count -gt 10 ]]; then
        log_warning "$update_count updates available"
        log_warning "Consider running 'sudo dnf update' before proceeding"
        
        if [[ "$SKIP_CONFIRMATION" == "false" ]]; then
            echo ""
            read -p "Do you want to update the system now? [Y/n]: " -n 1 -r
            echo ""
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                if [[ "$DRY_RUN" == "false" ]]; then
                    log_info "Updating system packages..."
                    sudo dnf update -y
                    log_success "System updated successfully"
                else
                    log_info "[DRY RUN] Would update system packages"
                fi
            fi
        fi
    else
        log_success "System is up to date"
    fi
}

# Check available disk space
check_disk_space() {
    log_info "Checking available disk space..."
    
    local root_space
    root_space=$(df -BG / | awk 'NR==2 {print $4}' | sed 's/G//')
    
    local home_space
    home_space=$(df -BG /home 2>/dev/null | awk 'NR==2 {print $4}' | sed 's/G//' || echo "$root_space")
    
    log_info "Available space: / = ${root_space}GB, /home = ${home_space}GB"
    
    if [[ $root_space -lt 10 ]]; then
        log_error "Insufficient disk space on / (${root_space}GB available, need at least 10GB)"
        exit 1
    elif [[ $root_space -lt 20 ]]; then
        log_warning "Low disk space on / (${root_space}GB available, recommended 20GB+)"
    else
        log_success "Sufficient disk space available"
    fi
    
    if [[ $home_space -lt 5 ]]; then
        log_warning "Low disk space on /home (${home_space}GB available)"
        log_warning "Consider cleaning up before installation"
    fi
}

# Check memory requirements
check_memory() {
    log_info "Checking system memory..."
    
    local total_ram
    total_ram=$(free -m | awk 'NR==2{print $2}')
    
    local total_ram_gb=$((total_ram / 1024))
    
    log_info "Total RAM: ${total_ram_gb}GB (${total_ram}MB)"
    
    if [[ $total_ram -lt 4096 ]]; then
        log_warning "Low system memory (${total_ram_gb}GB)"
        log_warning "Hyprland may run slowly with less than 4GB RAM"
    elif [[ $total_ram -lt 8192 ]]; then
        log_info "Adequate memory for basic Hyprland usage"
    else
        log_success "Plenty of memory for Hyprland and development work"
    fi
}

# Check for conflicting desktop environments
check_desktop_environments() {
    log_info "Checking for existing desktop environments..."
    
    local desktop_packages=(
        "gnome-shell"
        "plasma-desktop"
        "xfce4-session"
        "mate-session-manager"  
        "cinnamon-session"
    )
    
    local installed_desktops=()
    
    for pkg in "${desktop_packages[@]}"; do
        if dnf list installed "$pkg" &>/dev/null; then
            installed_desktops+=("$pkg")
        fi
    done
    
    if [[ ${#installed_desktops[@]} -gt 0 ]]; then
        log_warning "Existing desktop environments found: ${installed_desktops[*]}"
        log_warning "These may conflict with Hyprland setup"
        log_info "You can still proceed - just choose Hyprland at login"
    else
        log_success "No conflicting desktop environments detected"
    fi
}

# Check hardware requirements
check_hardware() {
    log_info "Checking hardware compatibility..."
    
    # Check for graphics card
    local gpu_info
    gpu_info=$(lspci | grep -i vga | head -1)
    
    if [[ -n "$gpu_info" ]]; then
        log_info "Graphics card: $gpu_info"
        
        if echo "$gpu_info" | grep -qi "nvidia"; then
            log_warning "NVIDIA GPU detected"
            log_warning "You may need additional drivers for optimal Wayland support"
        elif echo "$gpu_info" | grep -qi "amd\|radeon"; then
            log_success "AMD GPU detected - excellent Wayland support"
        elif echo "$gpu_info" | grep -qi "intel"; then
            log_success "Intel GPU detected - good Wayland support"
        fi
    else
        log_warning "Could not detect graphics card"
    fi
    
    # Check CPU info
    local cpu_info
    cpu_info=$(lscpu | grep "Model name" | cut -d: -f2 | xargs)
    log_info "CPU: $cpu_info"
}

# Main execution
main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Prerequisites Check"
    log_info "Verifying system requirements for Hyprland setup"
    log_info "Log file: $LOG_FILE"
    
    check_root
    check_fedora
    check_internet
    check_sudo
    check_dnf
    check_system_updates
    check_disk_space
    check_memory
    check_desktop_environments
    check_hardware
    
    echo ""
    log_success "Prerequisites check completed successfully!"
    log_info "Your system is ready for Fedora Hyprland setup"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

# Run main function
main "$@"