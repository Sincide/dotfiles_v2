#!/bin/bash

# Fedora Manual Installations Script
# Handles installations that can't be done through DNF

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-manual-installs_$(date +%Y%m%d_%H%M%S).log"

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

init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting Fedora manual installations - $(date)" >> "$LOG_FILE"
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
Fedora Manual Installations Script

This script handles installations that require manual setup or aren't available in repositories.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Manual installations:
    • zellij (Rust-based terminal multiplexer)
    • Additional tools as needed

EOF
}

# Install zellij via cargo if available
install_zellij() {
    log_section "Installing Zellij Terminal Multiplexer"
    
    # Check if already installed
    if command -v zellij &>/dev/null; then
        log_success "zellij is already installed"
        return 0
    fi
    
    # Check if cargo is available
    if ! command -v cargo &>/dev/null; then
        log_warning "cargo not found - cannot install zellij"
        log_info "Install rust/cargo package first: sudo dnf install rust cargo"
        return 1
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would install zellij via cargo"
        return 0
    fi
    
    log_info "Installing zellij via cargo (this may take several minutes)..."
    if cargo install --locked zellij; then
        log_success "zellij installed successfully via cargo"
        
        # Add cargo bin to PATH if not already there
        local cargo_bin="$HOME/.cargo/bin"
        if [[ -d "$cargo_bin" ]] && [[ ":$PATH:" != *":$cargo_bin:"* ]]; then
            log_info "Adding cargo bin to PATH for current session"
            export PATH="$PATH:$cargo_bin"
        fi
    else
        log_error "Failed to install zellij via cargo"
        return 1
    fi
}

# Show manual installation instructions
show_manual_instructions() {
    log_section "Manual Installation Instructions"
    
    log_info "Some packages require manual installation:"
    echo ""
    
    # cursor-bin (VS Code fork)
    if ! command -v cursor &>/dev/null; then
        log_warning "cursor-bin: Download AppImage from official site"
        echo "  • Visit: https://cursor.sh/"
        echo "  • Download the AppImage"
        echo "  • Make executable: chmod +x cursor.AppImage"
        echo "  • Move to: ~/.local/bin/cursor"
        echo ""
    else
        log_success "cursor command is available"
    fi
    
    # pokemon-colorscripts
    local pokemon_dir="$HOME/.local/share/pokemon-colorscripts"
    if [[ ! -d "$pokemon_dir" ]]; then
        log_warning "pokemon-colorscripts: Clone from GitHub"
        echo "  • git clone https://github.com/phoneybadger/pokemon-colorscripts.git"
        echo "  • cd pokemon-colorscripts && sudo ./install.sh"
        echo ""
    else
        log_success "pokemon-colorscripts is installed"
    fi
    
    # pipes.sh
    if ! command -v pipes.sh &>/dev/null; then
        log_warning "pipes.sh: Clone from GitHub"
        echo "  • git clone https://github.com/pipeseroni/pipes.sh.git"
        echo "  • cd pipes.sh && make install"
        echo ""
    else
        log_success "pipes.sh is available"
    fi
    
    # font-manager
    if ! command -v font-manager &>/dev/null; then
        log_warning "font-manager: Not available in Fedora repos"
        echo "  • Consider using gnome-font-viewer instead"
        echo "  • Or install from Flatpak if available"
        echo ""
    else
        log_success "font-manager is available"
    fi
    
    # dxvk-bin (for gaming)
    if [[ ! -d "$HOME/.local/share/dxvk" ]]; then
        log_warning "dxvk-bin: Download from GitHub releases"
        echo "  • Visit: https://github.com/doitsujin/dxvk/releases"
        echo "  • Download latest release"
        echo "  • Extract and follow installation instructions"
        echo ""
    else
        log_success "DXVK appears to be installed"
    fi
}

# Verify manual installations
verify_installations() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi
    
    log_section "Verifying Manual Installations"
    
    local tools=(
        "zellij:Terminal multiplexer"
        "cursor:Code editor"
    )
    
    local available_count=0
    
    for tool_info in "${tools[@]}"; do
        IFS=':' read -r tool description <<< "$tool_info"
        
        if command -v "$tool" &>/dev/null; then
            log_success "$tool ($description) is available"
            available_count=$((available_count + 1))
        else
            log_warning "$tool ($description) is not available"
        fi
    done
    
    log_info "Manual tools available: $available_count/${#tools[@]}"
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Manual Installations"
    log_info "Installing tools not available through package managers"
    log_info "Log file: $LOG_FILE"
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will install tools that require manual setup"
        log_info "Some installations may take time (cargo builds)"
        read -p "Continue with manual installations? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Installation cancelled by user"
            exit 0
        fi
    fi
    
    install_zellij
    show_manual_instructions
    verify_installations
    
    echo ""
    log_success "🔧 Manual installations completed!"
    log_info "Check the instructions above for remaining manual steps"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"