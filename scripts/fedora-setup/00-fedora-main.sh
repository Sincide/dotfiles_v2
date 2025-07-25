#!/bin/bash

# Fedora Hyprland Setup - Main Orchestration Script
# Modular approach based on existing Arch setup scripts

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-main-setup_$(date +%Y%m%d_%H%M%S).log"
readonly FEDORA_SETUP_DIR="${DOTFILES_DIR}/scripts/fedora-setup"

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
MINIMAL_INSTALL=false
SKIP_SERVICES=false
DEBUG=false

# Initialize logging
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting Fedora Hyprland setup - $(date)" >> "$LOG_FILE"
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
                log_info "Running in dry-run mode"
                shift
                ;;
            --yes)
                SKIP_CONFIRMATION=true
                log_info "Skipping confirmations"
                shift
                ;;
            --minimal)
                MINIMAL_INSTALL=true
                log_info "Minimal installation mode"
                shift
                ;;
            --skip-services)
                SKIP_SERVICES=true
                log_info "Skipping service setup"
                shift
                ;;
            --debug)
                DEBUG=true
                set -x  # Enable bash debug mode
                log_info "Debug mode enabled"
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
Fedora Hyprland Setup - Main Orchestration Script

This script runs a modular Fedora Hyprland desktop setup using individual
setup scripts adapted from the Arch Linux setup.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip all confirmation prompts  
    --minimal           Install only essential components
    --skip-services     Skip service configuration
    --debug             Enable detailed debugging output
    --help, -h          Show this help message

Setup Phases:
    Phase 1: Prerequisites & Repository Setup
    Phase 2: Package Installation (Essential, Development, Theming, etc.)
    Phase 3: Dotfiles Deployment  
    Phase 4: Services & Configuration
    Phase 5: User Setup & Optimization

Examples:
    $0                  Interactive full installation
    $0 --yes            Automated full installation
    $0 --minimal        Essential components only
    $0 --dry-run        Preview installation steps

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
    if [[ ! -f /etc/fedora-release ]]; then
        log_error "This script is designed for Fedora Linux"
        log_error "Detected OS: $(cat /etc/os-release | grep PRETTY_NAME | cut -d'"' -f2)"
        exit 1
    fi
    
    local fedora_version=$(rpm -E %fedora)
    log_success "Detected Fedora $fedora_version"
}

# Run a setup script safely
run_setup_script() {
    local script="$1"
    local description="$2"
    local required="$3"
    local script_path="$FEDORA_SETUP_DIR/$script"
    
    log_info "Running: $script ($description)"
    
    if [[ ! -f "$script_path" ]]; then
        if [[ "$required" == "required" ]]; then
            log_error "Required script not found: $script"
            return 1
        else
            log_warning "Optional script not found: $script"
            return 0
        fi
    fi
    
    if [[ ! -x "$script_path" ]]; then
        chmod +x "$script_path"
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would execute: $script"
        return 0
    fi
    
    # Pass through flags to sub-scripts
    local script_args=()
    [[ "$SKIP_CONFIRMATION" == "true" ]] && script_args+=("--yes")
    [[ "$DRY_RUN" == "true" ]] && script_args+=("--dry-run")
    [[ "$MINIMAL_INSTALL" == "true" ]] && script_args+=("--minimal")
    [[ "$DEBUG" == "true" ]] && script_args+=("--debug")
    
    if "$script_path" "${script_args[@]}"; then
        log_success "Completed: $script"
        return 0
    else
        local exit_code=$?
        if [[ "$required" == "required" ]]; then
            log_error "Required script failed: $script (exit code: $exit_code)"
            return 1
        else
            log_warning "Optional script failed: $script (exit code: $exit_code)"
            return 0
        fi
    fi
}

# Phase 1: Prerequisites and Repository Setup
phase_1_prerequisites() {
    log_section "Phase 1: Prerequisites & Repository Setup"
    
    run_setup_script "01-fedora-prerequisites.sh" "System prerequisites check" "required"
    run_setup_script "02-fedora-repositories.sh" "Repository setup (RPM Fusion, COPR)" "required"
}

# Phase 2: Package Installation
phase_2_packages() {
    log_section "Phase 2: Package Installation"
    
    run_setup_script "03-fedora-essential-packages.sh" "Essential system packages" "required"
    
    if [[ "$MINIMAL_INSTALL" == "false" ]]; then
        run_setup_script "04-fedora-development-packages.sh" "Development tools and languages" "optional"
        run_setup_script "05-fedora-theming-packages.sh" "Theming and customization" "optional"
        run_setup_script "06-fedora-multimedia-packages.sh" "Multimedia packages" "optional"
        run_setup_script "07-fedora-gaming-packages.sh" "Gaming packages" "optional"
        run_setup_script "08-fedora-optional-packages.sh" "Optional applications" "optional"
    else
        log_info "Minimal install mode: Skipping non-essential package categories"
    fi
    
    run_setup_script "09-fedora-copr-packages.sh" "COPR-specific packages" "optional"
    run_setup_script "10-fedora-flatpak-apps.sh" "Flatpak applications" "optional"
}

# Phase 3: Configuration and Dotfiles
phase_3_configuration() {
    log_section "Phase 3: Configuration & Dotfiles"
    
    # Use existing Arch scripts that should work on Fedora too
    run_setup_script "11-fedora-deploy-dotfiles.sh" "Deploy configuration files" "required"
    run_setup_script "12-fedora-setup-theming.sh" "Theming system setup" "required"
}

# Phase 4: Services and System Setup
phase_4_services() {
    log_section "Phase 4: Services & System Setup"
    
    if [[ "$SKIP_SERVICES" == "false" ]]; then
        run_setup_script "13-fedora-setup-services.sh" "Service management" "required"
    fi
    
    run_setup_script "14-fedora-user-groups.sh" "User groups configuration" "required"
    run_setup_script "15-fedora-shell-setup.sh" "Shell configuration (fish)" "optional"
}

# Phase 5: Final Setup and Optimization
phase_5_final() {
    log_section "Phase 5: Final Setup & Optimization"
    
    run_setup_script "16-fedora-ollama-setup.sh" "AI platform (Ollama) setup" "optional"
    run_setup_script "17-fedora-manual-installs.sh" "Manual installations" "optional"
    run_setup_script "18-fedora-system-optimization.sh" "System optimization" "optional"
}

# Show installation summary
show_installation_summary() {
    log_section "Installation Summary"
    
    local total_time=$((SECONDS / 60))
    log_info "Total installation time: ${total_time} minutes"
    
    log_info ""
    log_info "Installation completed with the following phases:"
    log_info "  ✅ Phase 1: Prerequisites & Repository Setup"
    log_info "  ✅ Phase 2: Package Installation"
    log_info "  ✅ Phase 3: Configuration & Dotfiles"
    
    if [[ "$SKIP_SERVICES" == "false" ]]; then
        log_info "  ✅ Phase 4: Services & System Setup"
    else
        log_info "  ⚠️  Phase 4: Services skipped"
    fi
    
    log_info "  ✅ Phase 5: Final Setup & Optimization"
    
    log_info ""
    log_info "Next steps:"
    log_info "  1. Log out and back in for group changes to take effect"
    log_info "  2. Start Hyprland desktop session"
    log_info "  3. Set up wallpaper: wallpaper-manager"
    log_info "  4. Check services: services status"
    log_info "  5. Test AI platform: ollama list"
    
    log_info ""
    log_info "Useful commands:"
    log_info "  dashboard               - Launch system dashboard"
    log_info "  services status         - Check all services"
    log_info "  theme-space            - Apply space theme"
    
    log_success "🎉 Fedora Hyprland setup completed successfully!"
    log_info "Enjoy your sophisticated Fedora + Hyprland desktop!"
}

# Main execution
main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Hyprland Setup - Main Script"
    log_info "Starting modular setup for user: $(whoami)"
    log_info "Log file: $LOG_FILE"
    log_info "Installation mode: $([ "$MINIMAL_INSTALL" == "true" ] && echo "Minimal" || echo "Full")"
    
    check_root
    check_fedora
    
    # Show what will be installed
    if [[ "$SKIP_CONFIRMATION" == "false" && "$DRY_RUN" == "false" ]]; then
        echo ""
        echo "This will install a complete Hyprland desktop environment on Fedora with:"
        echo "  • Modular package installation system"
        echo "  • Dynamic Material Design 3 theming system"
        echo "  • AI platform with local LLMs (Ollama)"
        echo "  • Advanced GPU monitoring and web dashboard"
        echo "  • Complete development environment"
        echo ""
        echo "Installation will take approximately 30-60 minutes depending on internet speed."
        echo ""
        read -p "Do you want to proceed with the Fedora Hyprland setup? [y/N]: " -n 1 -r
        echo ""
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Installation cancelled by user"
            exit 0
        fi
    fi
    
    # Record start time
    local start_time=$SECONDS
    
    # Execute installation phases
    phase_1_prerequisites
    phase_2_packages
    phase_3_configuration
    phase_4_services
    phase_5_final
    
    # Show summary
    show_installation_summary
    
    log_info "Check the complete log file: $LOG_FILE"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed. Use without --dry-run to perform actual installation."
    fi
}

# Run main function
main "$@"