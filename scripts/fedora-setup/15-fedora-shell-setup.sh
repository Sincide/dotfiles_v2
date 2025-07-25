#!/bin/bash

# Fedora Shell Setup Script
# Configures fish shell as default and sets up shell environment

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-shell-setup_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora shell setup - $(date)" >> "$LOG_FILE"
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
Fedora Shell Setup Script

This script configures the shell environment, primarily setting up fish shell as default.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Setup performed:
    • Install fish shell if not present
    • Add fish to /etc/shells
    • Set fish as user's default shell
    • Configure fish with dotfiles integration
    • Set up shell aliases and functions

EOF
}

# Install fish shell if not present
ensure_fish_installed() {
    log_section "Ensuring Fish Shell is Installed"
    
    if command -v fish &>/dev/null; then
        log_success "Fish shell is already installed"
        local fish_version
        fish_version=$(fish --version | cut -d' ' -f3)
        log_info "Fish version: $fish_version"
        return 0
    fi
    
    log_info "Fish shell not found, installing..."
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would install fish shell"
        return 0
    fi
    
    if sudo dnf install -y fish; then
        log_success "Fish shell installed successfully"
        # Refresh command hash
        hash -r
    else
        log_error "Failed to install fish shell"
        return 1
    fi
}

# Add fish to /etc/shells
setup_fish_shells() {
    log_section "Configuring Fish in System Shells"
    
    local fish_path
    fish_path=$(which fish)
    
    if [[ -z "$fish_path" ]]; then
        log_error "Fish shell not found in PATH"
        return 1
    fi
    
    log_info "Fish shell path: $fish_path"
    
    # Check if fish is already in /etc/shells
    if grep -q "^$fish_path$" /etc/shells 2>/dev/null; then
        log_success "Fish is already listed in /etc/shells"
        return 0
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would add $fish_path to /etc/shells"
        return 0
    fi
    
    log_info "Adding fish to /etc/shells..."
    if echo "$fish_path" | sudo tee -a /etc/shells >/dev/null; then
        log_success "Fish added to /etc/shells successfully"
    else
        log_error "Failed to add fish to /etc/shells"
        return 1
    fi
}

# Set fish as default shell
set_default_shell() {
    log_section "Setting Fish as Default Shell"
    
    local current_shell="$SHELL"
    local fish_path
    fish_path=$(which fish)
    
    log_info "Current shell: $current_shell"
    log_info "Target shell: $fish_path"
    
    # Check if fish is already the default shell
    if [[ "$current_shell" == "$fish_path" ]]; then
        log_success "Fish is already the default shell"
        return 0
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would change default shell to fish"
        return 0
    fi
    
    log_info "Changing default shell to fish..."
    if chsh -s "$fish_path"; then
        log_success "Default shell changed to fish"
        log_info "You'll need to log out and back in for the change to take effect"
        log_info "Or start a new fish session with: fish"
    else
        log_error "Failed to change default shell to fish"
        log_warning "You can do this manually with: chsh -s $fish_path"
        return 1
    fi
}

# Configure fish shell
configure_fish() {
    log_section "Configuring Fish Shell"
    
    local fish_config_dir="$HOME/.config/fish"
    local fish_config_file="$fish_config_dir/config.fish"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would configure fish shell"
        return 0
    fi
    
    # Create fish config directory
    if [[ ! -d "$fish_config_dir" ]]; then
        log_info "Creating fish config directory..."
        mkdir -p "$fish_config_dir"
        log_success "Fish config directory created"
    else
        log_success "Fish config directory already exists"
    fi
    
    # Check if our dotfiles fish config is already linked
    local dotfiles_fish_config="$DOTFILES_DIR/config/shell/fish/config.fish"
    
    if [[ -f "$dotfiles_fish_config" ]]; then
        # Check if it's already linked
        if [[ -L "$fish_config_file" ]] && [[ "$(readlink "$fish_config_file")" == "$dotfiles_fish_config" ]]; then
            log_success "Fish config is already linked to dotfiles"
        elif [[ -f "$fish_config_file" ]] && ! [[ -L "$fish_config_file" ]]; then
            log_warning "Existing fish config found, backing up..."
            mv "$fish_config_file" "$fish_config_file.backup.$(date +%Y%m%d_%H%M%S)"
            ln -sf "$dotfiles_fish_config" "$fish_config_file"
            log_success "Fish config linked to dotfiles (existing config backed up)"
        else
            ln -sf "$dotfiles_fish_config" "$fish_config_file"
            log_success "Fish config linked to dotfiles"
        fi
    else
        log_warning "Dotfiles fish config not found at: $dotfiles_fish_config"
        log_info "Fish will use default configuration"
    fi
    
    # Create functions directory if it doesn't exist
    local functions_dir="$fish_config_dir/functions"
    if [[ ! -d "$functions_dir" ]]; then
        mkdir -p "$functions_dir"
        log_success "Fish functions directory created"
    fi
    
    # Create completions directory if it doesn't exist
    local completions_dir="$fish_config_dir/completions"
    if [[ ! -d "$completions_dir" ]]; then
        mkdir -p "$completions_dir"
        log_success "Fish completions directory created"
    fi
}

# Set up fish aliases and functions
setup_fish_functions() {
    log_section "Setting Up Fish Functions and Aliases"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would set up fish functions"
        return 0
    fi
    
    local functions_dir="$HOME/.config/fish/functions"
    
    # Create a services management function
    local services_function="$functions_dir/services.fish"
    if [[ ! -f "$services_function" ]]; then
        log_info "Creating services management function..."
        cat > "$services_function" << 'EOF'
function services
    switch $argv[1]
        case status list
            echo "System services:"
            for service in libvirtd docker ollama NetworkManager
                if systemctl list-unit-files | grep -q "^$service.service"
                    set -l status (systemctl is-active $service 2>/dev/null || echo "inactive")
                    set -l enabled (systemctl is-enabled $service 2>/dev/null || echo "disabled")
                    echo "  $service: $status ($enabled)"
                end
            end
            echo ""
            echo "User services:"
            for service in ollama pipewire-pulse wireplumber
                if systemctl --user list-unit-files | grep -q "^$service.service"
                    set -l status (systemctl --user is-active $service 2>/dev/null || echo "inactive")
                    set -l enabled (systemctl --user is-enabled $service 2>/dev/null || echo "disabled")
                    echo "  $service: $status ($enabled)"
                end
            end
        case failed failures
            echo "Failed services:"
            systemctl --failed --no-pager
            echo ""
            echo "Failed user services:"
            systemctl --user --failed --no-pager
        case logs log
            if test (count $argv) -ge 2
                journalctl -u $argv[2] -f
            else
                echo "Usage: services logs <service-name>"
            end
        case restart
            if test (count $argv) -ge 2
                set -l service $argv[2]
                if systemctl list-unit-files | grep -q "^$service.service"
                    sudo systemctl restart $service
                    echo "Restarted system service: $service"
                else if systemctl --user list-unit-files | grep -q "^$service.service"
                    systemctl --user restart $service
                    echo "Restarted user service: $service"
                else
                    echo "Service not found: $service"
                end
            else
                echo "Usage: services restart <service-name>"
            end
        case '*'
            echo "Service management commands:"
            echo "  services status       - Show all service status"
            echo "  services failed       - Show failed services"
            echo "  services logs <name>  - Show service logs"
            echo "  services restart <name> - Restart service"
    end
end
EOF
        log_success "Services management function created"
    else
        log_success "Services management function already exists"
    fi
}

# Test fish configuration
test_fish_configuration() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi
    
    log_section "Testing Fish Configuration"
    
    # Test if fish can start without errors
    if fish -c "echo 'Fish shell test successful'" >/dev/null 2>&1; then
        log_success "Fish shell configuration test passed"
    else
        log_error "Fish shell configuration test failed"
        return 1
    fi
    
    # Test if key functions are available
    if fish -c "functions -q services" >/dev/null 2>&1; then
        log_success "Services function is available"
    else
        log_warning "Services function not available - this is normal if fish config isn't active yet"
    fi
}

# Show setup summary
show_setup_summary() {
    log_section "Shell Setup Summary"
    
    log_info "Shell setup completed with the following configuration:"
    log_info "  • Fish shell installed and configured"
    log_info "  • Fish set as default shell (requires logout/login to activate)"
    log_info "  • Fish config linked to dotfiles"
    log_info "  • Service management functions available"
    
    log_info ""
    log_info "To start using fish immediately:"
    log_info "  fish"
    log_info ""
    log_info "Useful fish commands:"
    log_info "  services status    - Check system services"
    log_info "  ll                 - Enhanced file listing"
    log_info "  ..                 - Navigate up one directory"
    log_info ""
    log_info "The new shell will be active after logout/login"
}

# Main execution
main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Shell Setup"
    log_info "Configuring shell environment with fish shell"
    log_info "Log file: $LOG_FILE"
    
    ensure_fish_installed
    setup_fish_shells
    set_default_shell
    configure_fish
    setup_fish_functions
    test_fish_configuration
    show_setup_summary
    
    echo ""
    log_success "🐟 Shell setup completed successfully!"
    log_info "Fish shell is now configured and ready to use"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

# Run main function
main "$@"
