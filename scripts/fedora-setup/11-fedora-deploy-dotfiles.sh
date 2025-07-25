#!/bin/bash

# Fedora Deploy Dotfiles Script
# Deploys configuration files by creating symlinks.

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-deploy-dotfiles_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora dotfiles deployment - $(date)" >> "$LOG_FILE"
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
Fedora Deploy Dotfiles Script

This script deploys configuration files from the dotfiles repository to the system.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Configurations deployed:
    • Hyprland, Waybar, Kitty, Fish, Dunst, Fuzzel, and more.

EOF
}

# Deploy configuration files by creating symlinks
deploy_dotfiles() {
    log_section "Deploying Configuration Files"

    local config_home="$HOME/.config"
    mkdir -p "$config_home"

    # List of configurations to deploy from 'config/' directory
    local configs_to_deploy=(
        "wm/hypr"
        "ui/waybar"
        "editors/kitty"
        "shell/fish"
        "ui/dunst"
        "ui/fuzzel"
        "tools/ranger"
        "tools/btop"
        "tools/fastfetch"
        "theming/cava"
        "theming/eww"
        "theming/nwg-look"
        "theming/qt5ct"
        "theming/qt6ct"
    )

    for config in "${configs_to_deploy[@]}"; do
        local source_path="$DOTFILES_DIR/config/$config"
        local target_name=$(basename "$source_path")
        local target_path="$config_home/$target_name"

        if [[ ! -d "$source_path" ]]; then
            log_warning "Source directory not found, skipping: $source_path"
            continue
        fi

        log_info "Deploying $target_name configuration..."

        if [[ "$DRY_RUN" == "true" ]]; then
            log_info "[DRY RUN] Would symlink $source_path to $target_path"
            continue
        fi

        # Backup existing config if it's a real file/dir and not a symlink
        if [[ -e "$target_path" ]] && [[ ! -L "$target_path" ]]; then
            local backup_path="${target_path}.backup.$(date +%Y%m%d_%H%M%S)"
            log_warning "Existing configuration found at $target_path. Backing up to $backup_path"
            mv "$target_path" "$backup_path"
        fi

        # Create symlink, overwriting if it exists
        ln -snf "$source_path" "$target_path"
        log_success "Symlinked $target_name to $target_path"
    done
}

# Verify key configurations are in place
verify_deployment() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return
    fi
    
    log_section "Verifying Configuration Deployment"

    local key_configs=(
        "$HOME/.config/hypr/hyprland.conf:Hyprland config"
        "$HOME/.config/waybar/config:Waybar config"
        "$HOME/.config/kitty/kitty.conf:Kitty config"
        "$HOME/.config/fish/config.fish:Fish config"
        "$HOME/.config/fuzzel/fuzzel.ini:Fuzzel config"
        "$HOME/.config/dunst/dunstrc:Dunst config"
    )

    local missing_configs=()

    for config_info in "${key_configs[@]}"; do
        IFS=':' read -r config_path description <<< "$config_info"

        if [[ -e "$config_path" ]]; then
            log_success "$description is deployed"
        else
            log_warning "$description is missing: $config_path"
            missing_configs+=("$description")
        fi
    done

    if [[ ${#missing_configs[@]} -eq 0 ]]; then
        log_success "All key configurations are deployed"
    else
        log_warning "Some key configurations are missing: ${missing_configs[*]}"
    fi
}

main() {
    parse_args "$@"
    init_logging

    log_section "Fedora Dotfiles Deployment"
    log_info "Deploying configuration files to system"
    log_info "Log file: $LOG_FILE"

    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will deploy dotfiles configurations to your home directory."
        log_info "Existing configurations will be backed up."
        read -p "Continue with dotfiles deployment? (Y/n): " -r
        echo
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            log_info "Deployment cancelled by user"
            exit 0
        fi
    fi

    deploy_dotfiles
    verify_deployment

    echo ""
    log_success "⚙️ Dotfiles deployment completed!"
    log_info "Your configuration files are now in place"

    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no files were deployed"
    fi

    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"
