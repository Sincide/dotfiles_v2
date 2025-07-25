#!/bin/bash

# Claude Code Development Setup Script for Fedora
# Author: Martin's Dotfiles - Modular Version
# Description: Setup Claude Code development environment

set -euo pipefail

# Configuration
readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/claude-code-setup-fedora_$(date +%Y%m%d_%H%M%S).log"
readonly CLAUDE_DIR="$DOTFILES_DIR/.claude"
readonly CLAUDE_VENV="$CLAUDE_DIR/venv"

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[0;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m' # No Color

# Flags
SKIP_CONFIRMATION=false
SKIP_PACKAGES=false
SKIP_VENV=false
SKIP_SCRIPTS=false
DRY_RUN=false

# Initialize logging
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting Claude Code setup for Fedora - $(date)" >> "$LOG_FILE"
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
    log_info "Checking prerequisites..."
    
    # Check if running as regular user
    if [[ $EUID -eq 0 ]]; then
        log_error "Do not run as root"
        exit 1
    fi
    
    # Check if python and pip are installed
    if ! command -v python3 &>/dev/null; then
        log_error "Python 3 is not installed. Please install it first."
        exit 1
    fi
    if ! command -v pip3 &>/dev/null; then
        log_error "pip for Python 3 is not installed. Please install it first."
        exit 1
    fi
    log_success "Python 3 and pip are available"
    
    log_success "Prerequisites check passed"
}

# Install system packages
install_system_packages() {
    if [[ "$SKIP_PACKAGES" == "true" ]]; then
        log_info "Skipping system package installation"
        return 0
    fi
    
    log_section "Installing System Packages"
    
    local packages=(
        "python3-pip"
        "python3-venv"
        "git"
        "jq"
        "curl"
        "python3-devel" # For building some Python packages
    )
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would install system packages: ${packages[*]}"
        return 0
    fi
    
    if [[ "$SKIP_CONFIRMATION" != "true" ]]; then
        echo ""
        read -p "Install Claude Code system dependencies? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Skipped system package installation"
            return 0
        fi
    fi
    
    log_info "Installing system packages via dnf..."
    if sudo dnf install -y "${packages[@]}"; then
        log_success "System packages installed successfully"
    else
        log_error "Failed to install system packages"
        return 1
    fi
}

# Setup Python virtual environment
setup_python_venv() {
    if [[ "$SKIP_VENV" == "true" ]]; then
        log_info "Skipping Python virtual environment setup"
        return 0
    fi
    
    log_section "Setting up Python Virtual Environment"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would setup Python virtual environment at $CLAUDE_VENV"
        return 0
    fi
    
    if [[ "$SKIP_CONFIRMATION" != "true" ]]; then
        echo ""
        read -p "Setup Python virtual environment for Claude Code? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Skipped Python virtual environment setup"
            return 0
        fi
    fi
    
    if [[ -d "$CLAUDE_VENV" ]]; then
        log_warning "Virtual environment already exists at $CLAUDE_VENV"
        if [[ "$SKIP_CONFIRMATION" != "true" ]]; then
            read -p "Remove existing virtual environment and recreate? (y/N): " -r
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                log_info "Keeping existing virtual environment"
                return 0
            fi
        fi
        log_info "Removing existing virtual environment..."
        rm -rf "$CLAUDE_VENV"
    fi
    
    log_info "Creating virtual environment..."
    if python3 -m venv "$CLAUDE_VENV"; then
        log_success "Virtual environment created"
    else
        log_error "Failed to create virtual environment"
        return 1
    fi
    
    log_info "Activating virtual environment and installing dependencies..."
    # shellcheck source=/dev/null
    source "$CLAUDE_VENV/bin/activate"
    
    if [[ -f "$CLAUDE_DIR/requirements.txt" ]]; then
        if pip install -r "$CLAUDE_DIR/requirements.txt"; then
            log_success "Python dependencies installed"
        else
            log_error "Failed to install Python dependencies"
            deactivate || true
            return 1
        fi
    else
        log_warning "$CLAUDE_DIR/requirements.txt not found, skipping Python dependency installation"
    fi
    
    deactivate || true
    log_success "Python virtual environment setup completed"
}

# Deploy Claude Code scripts
deploy_claude_scripts() {
    if [[ "$SKIP_SCRIPTS" == "true" ]]; then
        log_info "Skipping Claude Code script deployment"
        return 0
    fi
    
    log_section "Deploying Claude Code Scripts"
    
    local source_scripts_dir="$DOTFILES_DIR/scripts/ai"
    local target_bin_dir="$HOME/.local/bin"
    
    local scripts_to_deploy=(
        "claude_monitor.py"
        "claude_waybar.py"
        "ai-health.fish"
        "log-analyzer"
        "realtime_log_analyzer.py"
    )
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would deploy Claude Code scripts: ${scripts_to_deploy[*]}"
        return 0
    fi
    
    mkdir -p "$target_bin_dir"
    
    local deployed_count=0
    for script in "${scripts_to_deploy[@]}"; do
        local source_path="$source_scripts_dir/$script"
        local target_path="$target_bin_dir/$script"
        
        if [[ ! -f "$source_path" ]]; then
            log_warning "Source script not found, skipping: $source_path"
            continue
        fi
        
        log_info "Deploying: $script"
        if cp "$source_path" "$target_path"; then
            chmod +x "$target_path"
            log_success "Deployed and made executable: $script"
            deployed_count=$((deployed_count + 1))
        else
            log_error "Failed to deploy: $script"
        fi
    done
    
    log_success "Deployed $deployed_count Claude Code scripts"
}

# Configure Claude Code settings
configure_claude_settings() {
    log_section "Configuring Claude Code Settings"
    
    local settings_source="$CLAUDE_DIR/settings.local.json"
    local settings_target="$HOME/.config/claude/settings.local.json"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would configure Claude Code settings"
        return 0
    fi
    
    mkdir -p "$(dirname "$settings_target")"
    
    if [[ -f "$settings_source" ]]; then
        log_info "Copying settings.local.json..."
        if cp "$settings_source" "$settings_target"; then
            log_success "settings.local.json copied to $settings_target"
        else
            log_error "Failed to copy settings.local.json"
        fi
    else
        log_warning "$settings_source not found, skipping settings configuration"
    fi
}

# Show usage
show_usage() {
    cat << EOF
Usage: $SCRIPT_NAME [OPTIONS]

Setup Claude Code development environment.

OPTIONS:
    -h, --help              Show this help message
    -n, --dry-run           Show what would be done without making changes
    -y, --yes               Skip confirmation prompts
    --skip-packages         Skip system package installation
    --skip-venv             Skip Python virtual environment setup
    --skip-scripts          Skip Claude Code script deployment

DESCRIPTION:
    This script sets up the necessary environment for Claude Code development,
    including system dependencies, Python virtual environment, and scripts.

FEATURES:
    • Installs required system packages (Python, git, etc.)
    • Creates and configures a dedicated Python virtual environment
    • Installs Python dependencies from requirements.txt
    • Deploys Claude Code utility scripts
    • Configures Claude Code settings

REQUIREMENTS:
    • Internet connection
    • Sudo access

EXAMPLES:
    $SCRIPT_NAME                    # Full Claude Code setup
    $SCRIPT_NAME --skip-venv        # Setup without virtual environment
    $SCRIPT_NAME -n                 # Dry run to see what would be done
    $SCRIPT_NAME -y                 # Setup without confirmations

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
            -n|--dry-run)
                DRY_RUN=true
                shift
                ;;
            -y|--yes)
                SKIP_CONFIRMATION=true
                shift
                ;;
            --skip-packages)
                SKIP_PACKAGES=true
                shift
                ;;
            --skip-venv)
                SKIP_VENV=true
                shift
                ;;
            --skip-scripts)
                SKIP_SCRIPTS=true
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
    
    echo "=== Claude Code Development Setup ==="
    echo "Log file: $LOG_FILE"
    echo "Dotfiles directory: $DOTFILES_DIR"
    echo
    
    check_prerequisites
    install_system_packages
    setup_python_venv
    deploy_claude_scripts
    configure_claude_settings
    
    echo
    if [[ "$DRY_RUN" == "true" ]]; then
        log_success "Dry run completed - no changes were made"
    else
        log_success "Claude Code development environment setup completed!"
        log_info "You can now activate the virtual environment with: source $CLAUDE_VENV/bin/activate"
        log_info "And run Claude Code scripts from ~/.local/bin"
    fi
    
    echo "Log file: $LOG_FILE"
}

# Run main function
main "$@"
