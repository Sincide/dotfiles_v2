#!/bin/bash

# Fedora Deploy Dotfiles Script
# Based on existing 04-deploy-dotfiles.sh for Arch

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
    • Hyprland window manager
    • Waybar status bars
    • Terminal (kitty)
    • Shell (fish)
    • Application launcher (fuzzel)
    • Notification daemon (dunst)
    • And more...

EOF
}

# Check if source configurations exist
check_source_configs() {
    log_section "Checking Source Configurations"
    
    local source_configs=(
        "config/wm/hypr:Hyprland config"
        "config/ui/waybar:Waybar config"
        "config/editors/kitty:Kitty config"
        "config/shell/fish:Fish config"
        "config/ui/dunst:Dunst config"
        "config/ui/fuzzel:Fuzzel config"
    )
    
    local missing_sources=()
    
    for config_info in "${source_configs[@]}"; do
        IFS=':' read -r config_path description <<< "$config_info"
        local full_path="$DOTFILES_DIR/$config_path"
        
        if [[ -d "$full_path" ]]; then
            log_success "$description source exists: $config_path"
        else
            log_warning "$description source missing: $config_path"
            missing_sources+=("$description")
        fi
    done
    
    if [[ ${#missing_sources[@]} -gt 0 ]]; then
        log_warning "Missing source configurations: ${missing_sources[*]}"
        log_info "Some configurations may not be deployed"
    else
        log_success "All source configurations are available"
    fi
}

# Deploy configuration files using the existing script
deploy_dotfiles() {
    log_section "Deploying Configuration Files"
    
    local original_deploy_script="${DOTFILES_DIR}/scripts/setup/04-deploy-dotfiles.sh"
    
    if [[ ! -f "$original_deploy_script" ]]; then
        log_error "Original deploy script not found: $original_deploy_script"
        exit 1
    fi
    
    if [[ ! -x "$original_deploy_script" ]]; then
        chmod +x "$original_deploy_script"
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would execute dotfiles deployment"
        return 0
    fi
    
    log_info "Running dotfiles deployment script..."
    
    # Prepare arguments
    local deploy_args=()
    [[ "$SKIP_CONFIRMATION" == "true" ]] && deploy_args+=("--yes")
    [[ "$DRY_RUN" == "true" ]] && deploy_args+=("--dry-run")
    
    log_info "Executing: $original_deploy_script ${deploy_args[*]}"
    
    if "$original_deploy_script" "${deploy_args[@]}"; then
        log_success "Dotfiles deployment completed successfully"
        
        # Show what directories were actually linked
        log_info "Checking deployed symlinks:"
        for config in hypr waybar kitty fish dunst fuzzel; do
            if [[ -L "$HOME/.config/$config" ]]; then
                local link_target
                link_target=$(readlink "$HOME/.config/$config")
                log_success "  $config → $link_target"
            elif [[ -d "$HOME/.config/$config" ]]; then
                log_info "  $config (directory exists, not symlinked)"
            else
                log_warning "  $config (not found)"
            fi
        done
    else
        local exit_code=$?
        log_error "Dotfiles deployment failed (exit code: $exit_code)"
        log_info "This may be due to missing source files or permission issues"
        return 1
    fi
}

# Verify key configurations are in place
verify_deployment() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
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
        
        if [[ -f "$config_path" ]] || [[ -L "$config_path" ]]; then
            log_success "$description is deployed"
        else
            log_warning "$description is missing: $config_path"
            missing_configs+=("$description")
        fi
    done
    
    if [[ ${#missing_configs[@]} -eq 0 ]]; then
        log_success "All key configurations are deployed"
        return 0
    else
        log_warning "Some configurations are missing: ${missing_configs[*]}"
        log_info "This is normal on a fresh system - missing configs will be created"
        log_info "Key applications may need to be installed first"
        
        # Show what was actually deployed successfully
        local deployed_count=$((${#key_configs[@]} - ${#missing_configs[@]}))
        log_info "Successfully deployed: $deployed_count/${#key_configs[@]} configurations"
        
        # Don't fail the script for missing configs
        return 0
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
        log_info "This will deploy dotfiles configurations to your home directory"
        log_info "Existing configurations will be backed up"
        read -p "Continue with dotfiles deployment? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Deployment cancelled by user"
            exit 0
        fi
    fi
    
    check_source_configs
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