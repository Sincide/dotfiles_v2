#!/bin/bash

# Fedora Development Packages Installation Script
# Programming languages, tools, and development environment

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-development-packages_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora development packages installation - $(date)" >> "$LOG_FILE"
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
Fedora Development Packages Installation Script

This script installs programming languages, development tools, and IDEs.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be installed without installing
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Package categories:
    • Programming languages (Python, Node.js, Rust, Go, etc.)
    • Build tools and compilers
    • Version control tools
    • Text editors and IDEs
    • Development utilities
    • Container tools
    • Network tools
    • Terminal tools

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
    
    # Individual package installation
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

# Get development packages
get_development_packages() {
    local packages=(
        # Programming languages
        "python3"
        "python3-pip"
        "python3-pytz"
        "nodejs"
        "npm"
        "rust"
        "cargo"
        "golang"
        "lua"
        
        # Build tools and compilers
        "gcc"
        "clang"
        "cmake"
        "make"
        "ninja-build"
        "meson"
        
        # Version control
        "git-lfs"
        "gh"
        
        # Text editors and IDEs
        "neovim"
        
        # Development tools
        "ripgrep"
        "fd-find"
        "fzf"
        "bat"
        "zoxide"
        "jq"
        
        # Container tools
        "moby-engine"
        "docker-compose"
        "podman"
        
        # Network tools
        "wireshark"
        "nmap"
        "tcpdump"
        
        # Terminal tools
        "kitty"
        "fish"
        "tmux"
        
        # Documentation
        "man-db"
        "man-pages"
        "tldr"
        
        # Performance profiling
        "perf"
    )
    
    printf '%s\n' "${packages[@]}"
}

# Main execution
main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Development Packages Installation"
    log_info "Installing programming languages and development tools"
    log_info "Log file: $LOG_FILE"
    
    local development_packages
    readarray -t development_packages < <(get_development_packages)
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will install ${#development_packages[@]} development packages"
        read -p "Continue with development packages installation? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Installation cancelled by user"
            exit 0
        fi
    fi
    
    install_packages "Development" "${development_packages[@]}"
    
    echo ""
    log_success "🛠️ Development packages installation completed!"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no packages were installed"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

# Run main function
main "$@"