#!/bin/bash
#
# OpenAI Codex CLI Installation and Update Script
# Installs or updates OpenAI's experimental AI coding agent
# Repository: https://github.com/openai/codex
#

set -euo pipefail  # Exit on error, undefined vars, pipe failures

# Script configuration
readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/codex-cli_$(date +%Y%m%d_%H%M%S).log"

# Text formatting
readonly BOLD="\e[1m"
readonly RED="\e[31m"
readonly GREEN="\e[32m"
readonly YELLOW="\e[33m"
readonly BLUE="\e[34m"
readonly CYAN="\e[36m"
readonly RESET="\e[0m"

# Create logs directory if it doesn't exist
mkdir -p "$LOG_DIR"

# Logging functions
log_info() {
    local message="$1"
    echo -e "${BLUE}[INFO]${RESET} $message" | tee -a "$LOG_FILE"
}

log_success() {
    local message="$1"
    echo -e "${GREEN}[SUCCESS]${RESET} $message" | tee -a "$LOG_FILE"
}

log_warning() {
    local message="$1"
    echo -e "${YELLOW}[WARNING]${RESET} $message" | tee -a "$LOG_FILE"
}

log_error() {
    local message="$1"
    echo -e "${RED}[ERROR]${RESET} $message" | tee -a "$LOG_FILE"
}

log_section() {
    local message="$1"
    echo -e "\n${CYAN}${BOLD}=== $message ===${RESET}" | tee -a "$LOG_FILE"
}

# Check if running as root (we don't want this)
check_not_root() {
    if [ "$(id -u)" -eq 0 ]; then
        log_error "This script should NOT be run as root!"
        log_error "Codex CLI should be installed as a regular user."
        exit 1
    fi
}

# Check system compatibility
check_system_compatibility() {
    log_section "Checking System Compatibility"
    
    # Check OS
    if ! grep -q "ID=arch" /etc/os-release 2>/dev/null; then
        log_warning "This script is designed for Arch Linux"
        log_warning "Codex CLI supports Ubuntu 20.04+/Debian 10+ officially"
        read -p "Continue anyway? [y/N] " -r response
        if [[ ! "$response" =~ ^[Yy]$ ]]; then
            log_info "Installation cancelled by user"
            exit 0
        fi
    else
        log_success "Arch Linux detected"
    fi
    
    # Check RAM (4-8 GB recommended)
    local ram_gb
    ram_gb=$(free -g | awk '/^Mem:/{print $2}')
    if [ "$ram_gb" -lt 4 ]; then
        log_warning "Low RAM detected (${ram_gb}GB). Codex CLI recommends 4-8GB"
    else
        log_success "RAM: ${ram_gb}GB (sufficient for Codex CLI)"
    fi
}

# Configure npm for user-space global installations
configure_npm() {
    log_section "Configuring npm for User-Space Installation"
    
    # Set up npm global directory in user home
    local npm_global_dir="$HOME/.npm-global"
    
    if [ ! -d "$npm_global_dir" ]; then
        log_info "Creating npm global directory: $npm_global_dir"
        mkdir -p "$npm_global_dir"
    fi
    
    # Configure npm to use user directory
    log_info "Configuring npm prefix to: $npm_global_dir"
    npm config set prefix "$npm_global_dir"
    
    # Add to PATH if not already there
    if [[ ":$PATH:" != *":$npm_global_dir/bin:"* ]]; then
        log_info "Adding npm global bin to PATH for current session"
        export PATH="$npm_global_dir/bin:$PATH"
        
        # Add to shell profile if not already there
        local shell_rc=""
        if [ -n "${FISH_VERSION:-}" ] || [ "${SHELL##*/}" = "fish" ]; then
            shell_rc="$HOME/.config/fish/config.fish"
        elif [ -f "$HOME/.zshrc" ]; then
            shell_rc="$HOME/.zshrc"
        elif [ -f "$HOME/.bashrc" ]; then
            shell_rc="$HOME/.bashrc"
        fi
        
        if [ -n "$shell_rc" ] && [ -f "$shell_rc" ]; then
            if ! grep -q "npm-global/bin" "$shell_rc"; then
                log_info "Adding npm global bin to $shell_rc"
                echo "" >> "$shell_rc"
                echo "# npm global packages" >> "$shell_rc"
                echo "export PATH=\"\$HOME/.npm-global/bin:\$PATH\"" >> "$shell_rc"
            fi
        fi
    fi
    
    log_success "npm configured for user-space global installations"
}

# Check and install Node.js if needed
check_nodejs() {
    log_section "Checking Node.js Installation"
    
    if ! command -v node >/dev/null 2>&1; then
        log_warning "Node.js not found. Installing via pacman..."
        if ! pacman -Q nodejs npm >/dev/null 2>&1; then
            log_info "Installing Node.js and npm..."
            if ! sudo pacman -S --noconfirm nodejs npm; then
                log_error "Failed to install Node.js"
                exit 1
            fi
        fi
    fi
    
    local node_version
    node_version=$(node --version)
    log_success "Node.js version: $node_version"
    
    # Check npm
    if ! command -v npm >/dev/null 2>&1; then
        log_error "npm not found after Node.js installation"
        exit 1
    fi
    
    local npm_version
    npm_version=$(npm --version)
    log_success "npm version: $npm_version"
    
    # Configure npm for user-space installations
    configure_npm
}

# Check if Codex CLI is already installed
check_codex_installation() {
    log_section "Checking Current Codex CLI Installation"
    
    if command -v codex >/dev/null 2>&1; then
        local current_version
        current_version=$(codex --version 2>/dev/null || echo "unknown")
        log_info "Codex CLI currently installed: $current_version"
        return 0
    else
        log_info "Codex CLI not currently installed"
        return 1
    fi
}

# Install or update Codex CLI
install_or_update_codex() {
    local action="install"
    
    if check_codex_installation; then
        action="update"
        log_section "Updating Codex CLI"
    else
        log_section "Installing Codex CLI"
    fi
    
    log_info "Running npm $action for @openai/codex..."
    
    # Use npm global install/update (now configured for user-space)
    if npm "$action" -g @openai/codex; then
        log_success "Codex CLI ${action}ed successfully!"
    else
        log_error "Failed to $action Codex CLI via npm"
        log_error "Check the npm configuration and try again"
        exit 1
    fi
    
    # Verify installation (refresh PATH first)
    export PATH="$HOME/.npm-global/bin:$PATH"
    
    if command -v codex >/dev/null 2>&1; then
        local new_version
        new_version=$(codex --version 2>/dev/null || echo "unknown")
        log_success "Codex CLI is now available: $new_version"
    else
        # Check if it exists in the npm global directory
        if [ -f "$HOME/.npm-global/bin/codex" ]; then
            log_warning "Installation completed but codex not in current PATH"
            log_info "Please restart your shell or run: source ~/.config/fish/config.fish"
            log_info "Or add to PATH: export PATH=\"\$HOME/.npm-global/bin:\$PATH\""
        else
            log_error "Installation completed but codex command not found"
        fi
    fi
}

# Check for Git (optional but recommended)
check_git() {
    log_section "Checking Git Installation"
    
    if command -v git >/dev/null 2>&1; then
        local git_version
        git_version=$(git --version)
        log_success "$git_version (recommended for Codex CLI)"
    else
        log_warning "Git not found. Installing..."
        if ! sudo pacman -S --noconfirm git; then
            log_warning "Failed to install Git (optional dependency)"
        else
            log_success "Git installed successfully"
        fi
    fi
}

# Print usage information
print_usage_info() {
    log_section "Codex CLI Usage Information"
    
    echo -e "${BOLD}Getting Started:${RESET}"
    echo "1. Run 'codex' to start interactive mode"
    echo "2. Sign in with your ChatGPT account or OpenAI API key"
    echo "3. Use 'codex --help' for all available options"
    echo ""
    echo -e "${BOLD}Key Features:${RESET}"
    echo "• Interactive AI coding assistance"
    echo "• Code refactoring and test generation"
    echo "• Code explanation and documentation"
    echo "• Strong sandbox security by default"
    echo ""
    echo -e "${BOLD}Authentication Options:${RESET}"
    echo "• ChatGPT account (recommended for most users)"
    echo "• OpenAI API key (for programmatic access)"
    echo ""
    echo -e "${BOLD}Documentation:${RESET}"
    echo "• GitHub: https://github.com/openai/codex"
    echo "• Run 'codex --help' for detailed command options"
    echo ""
    echo -e "${YELLOW}Note: This is an experimental project under active development${RESET}"
}

# Print summary
print_summary() {
    log_section "Installation Summary"
    
    if command -v codex >/dev/null 2>&1; then
        local codex_version
        codex_version=$(codex --version 2>/dev/null || echo "unknown")
        log_success "✓ OpenAI Codex CLI installed: $codex_version"
        log_success "✓ Available in PATH: $(which codex)"
        
        # Check if this is first install
        if [ ! -f "$HOME/.config/codex/config.json" ]; then
            log_info "First-time setup: Run 'codex' to authenticate"
        else
            log_info "Configuration exists: Ready to use"
        fi
    else
        log_error "✗ Installation verification failed"
        return 1
    fi
    
    echo ""
    echo -e "${BOLD}Quick Start:${RESET}"
    echo "Run: ${CYAN}codex${RESET}"
    echo ""
    log_info "Installation log saved to: $LOG_FILE"
}

# Main execution
main() {
    log_section "OpenAI Codex CLI Installation Script"
    log_info "Repository: https://github.com/openai/codex"
    log_info "Log file: $LOG_FILE"
    
    # Pre-flight checks
    check_not_root
    check_system_compatibility
    
    # Dependencies
    check_nodejs
    check_git
    
    # Main installation
    install_or_update_codex
    
    # Post-installation
    print_usage_info
    print_summary
    
    log_success "Script completed successfully!"
}

# CLI argument handling
case "${1:-}" in
    --help|-h)
        echo "Usage: $0 [OPTIONS]"
        echo ""
        echo "Install or update OpenAI Codex CLI on Arch Linux"
        echo ""
        echo "OPTIONS:"
        echo "  --help, -h    Show this help message"
        echo "  --version     Check current Codex CLI version"
        echo "  --update      Force update check"
        echo ""
        echo "Examples:"
        echo "  $0                    # Install or update Codex CLI"
        echo "  $0 --version          # Check current version"
        echo ""
        exit 0
        ;;
    --version)
        if command -v codex >/dev/null 2>&1; then
            codex --version
        else
            echo "Codex CLI not installed"
            exit 1
        fi
        exit 0
        ;;
    --update)
        log_info "Forcing update check..."
        check_nodejs
        npm update -g @openai/codex
        exit 0
        ;;
    "")
        # No arguments, run main installation
        main
        ;;
    *)
        echo "Unknown option: $1"
        echo "Use --help for usage information"
        exit 1
        ;;
esac