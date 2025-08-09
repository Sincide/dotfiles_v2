#!/bin/bash

# Dashboard Setup Script
# Author: Martin's Dotfiles - Modular Version
# Description: Setup dashboard dependencies and configuration

set -euo pipefail

# Configuration
readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/dashboard-setup_$(date +%Y%m%d_%H%M%S).log"

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[0;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m' # No Color

# Flags
SKIP_CONFIRMATION=false
DRY_RUN=false

# Initialize logging
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting dashboard setup - $(date)" >> "$LOG_FILE"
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

# Check prerequisites
check_prerequisites() {
    log_info "Checking dashboard prerequisites..."
    
    # Check Python
    if command -v python3 >/dev/null 2>&1; then
        local python_version
        python_version=$(python3 --version 2>&1 | cut -d' ' -f2)
        log_success "Python 3 available: $python_version"
    else
        log_error "Python 3 is required for the dashboard"
        return 1
    fi
    
    # Check Fish shell
    if command -v fish >/dev/null 2>&1; then
        log_success "Fish shell available"
    else
        log_warning "Fish shell not found - dashboard launcher may not work"
    fi
    
    # Check dashboard files
    if [[ -f "$DOTFILES_DIR/apps/dashboard/evil_space_dashboard.py" ]]; then
        log_success "Dashboard application found"
    else
        log_error "Dashboard application not found"
        return 1
    fi
    
    return 0
}

# Install dashboard dependencies
install_dependencies() {
    log_section "Installing Dashboard Dependencies"
    
    local packages=(
        "python-psutil"      # System monitoring
        "rocm-smi-lib"       # AMD GPU monitoring (optional)
    )
    
    log_info "Installing dashboard packages..."
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would install: ${packages[*]}"
        return 0
    fi
    
    # Install python-psutil (required for full monitoring)
    echo "PROGRESS:1:2:python-psutil:Dashboard"
    if pacman -Qi python-psutil >/dev/null 2>&1; then
        log_success "python-psutil already installed (1/2)"
    else
        log_info "Installing python-psutil... (1/2)"
        if sudo pacman -S --needed --noconfirm python-psutil; then
            log_success "python-psutil installed"
        else
            log_error "Failed to install python-psutil"
            return 1
        fi
    fi
    
    # Install rocm-smi-lib (optional for GPU monitoring)
    echo "PROGRESS:2:2:rocm-smi-lib:Dashboard"
    if pacman -Qi rocm-smi-lib >/dev/null 2>&1; then
        log_success "rocm-smi-lib already installed (2/2)"
    else
        log_info "Installing rocm-smi-lib for GPU monitoring... (2/2)"
        if sudo pacman -S --needed --noconfirm rocm-smi-lib; then
            log_success "rocm-smi-lib installed"
        else
            log_warning "Failed to install rocm-smi-lib (GPU monitoring may be limited)"
        fi
    fi
    
    log_success "Dashboard dependencies installation completed"
}

# Create dashboard data directory
setup_dashboard_data() {
    log_section "Setting Up Dashboard Data Directory"
    
    local data_dir="$DOTFILES_DIR/apps/dashboard/data"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would create data directory: $data_dir"
        return 0
    fi
    
    if [[ ! -d "$data_dir" ]]; then
        log_info "Creating dashboard data directory..."
        mkdir -p "$data_dir"
        log_success "Dashboard data directory created: $data_dir"
    else
        log_success "Dashboard data directory already exists: $data_dir"
    fi
}

# Test dashboard functionality
test_dashboard() {
    log_section "Testing Dashboard Functionality"
    
    local dashboard_script="$DOTFILES_DIR/apps/dashboard/evil_space_dashboard.py"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would test dashboard functionality"
        return 0
    fi
    
    log_info "Testing dashboard application..."
    
    # Test basic Python syntax
    if python3 -m py_compile "$dashboard_script"; then
        log_success "Dashboard application syntax is valid"
    else
        log_error "Dashboard application has syntax errors"
        return 1
    fi
    
    # Test dependencies
    if python3 -c "import psutil; print('psutil OK')" 2>/dev/null; then
        log_success "psutil module is working"
    else
        log_warning "psutil module not available - limited monitoring"
    fi
    
    log_success "Dashboard functionality test completed"
}

# Show usage information
show_usage() {
    cat << EOF
Usage: $SCRIPT_NAME [OPTIONS]

Setup Evil Space dashboard dependencies and configuration.

OPTIONS:
    -h, --help              Show this help message
    -y, --yes               Skip confirmation prompts
    -n, --dry-run           Show what would be done without doing it
    --log-dir DIR           Custom log directory (default: ~/dotfiles/logs)
    --dotfiles-dir DIR      Custom dotfiles directory (default: auto-detect)

DESCRIPTION:
    This script sets up the Evil Space dashboard by:
    • Installing required Python packages (python-psutil)
    • Installing optional GPU monitoring (rocm-smi-lib)
    • Creating dashboard data directory
    • Testing dashboard functionality

DEPENDENCIES INSTALLED:
    • python-psutil - Full system monitoring capabilities
    • rocm-smi-lib - AMD GPU monitoring support

EXAMPLES:
    $SCRIPT_NAME                    # Interactive setup
    $SCRIPT_NAME -y                 # Automated setup
    $SCRIPT_NAME -n                 # Dry run to see what would be done

AFTER SETUP:
    Launch dashboard: cd ~/dotfiles && fish apps/dashboard/start_dashboard.fish
    Access at: http://localhost:8080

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
            -n|--dry-run)
                DRY_RUN=true
                shift
                ;;
            --log-dir)
                if [[ -n "${2:-}" ]]; then
                    LOG_DIR="$2"
                    LOG_FILE="${LOG_DIR}/dashboard-setup_$(date +%Y%m%d_%H%M%S).log"
                    shift 2
                else
                    log_error "--log-dir requires a directory path"
                    exit 1
                fi
                ;;
            --dotfiles-dir)
                if [[ -n "${2:-}" ]]; then
                    DOTFILES_DIR="$2"
                    shift 2
                else
                    log_error "--dotfiles-dir requires a directory path"
                    exit 1
                fi
                ;;
            --minimal)
                # Minimal mode - dashboard script doesn't need special minimal behavior
                log_info "Minimal mode detected"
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
    
    echo "=== Evil Space Dashboard Setup ==="
    echo "Log file: $LOG_FILE"
    echo "Dotfiles directory: $DOTFILES_DIR"
    echo
    
    if [[ "$SKIP_CONFIRMATION" == "false" && "$DRY_RUN" == "false" ]]; then
        echo "This will set up the Evil Space dashboard with:"
        echo "  • System monitoring dependencies (python-psutil)"
        echo "  • AMD GPU monitoring support (rocm-smi-lib)"
        echo "  • Dashboard data directory"
        echo
        read -p "Continue with dashboard setup? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Dashboard setup cancelled by user"
            exit 0
        fi
    fi
    
    # Execute setup steps
    check_prerequisites
    install_dependencies
    setup_dashboard_data
    test_dashboard
    
    echo
    log_success "🎉 Dashboard setup completed successfully!"
    echo
    log_info "To launch the dashboard:"
    log_info "  cd ~/dotfiles"
    log_info "  fish apps/dashboard/start_dashboard.fish"
    log_info ""
    log_info "Then access at: http://localhost:8080"
    echo
    log_info "Check the log file: $LOG_FILE"
}

# Run main function
main "$@" 