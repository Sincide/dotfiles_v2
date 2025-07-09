#!/bin/bash

# Scripts Deployment Script
# Author: Martin's Dotfiles - Script Linking
# Description: Deploy executable scripts to ~/.local/bin with symlinks

set -euo pipefail

# Configuration
readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/deploy-scripts_$(date +%Y%m%d_%H%M%S).log"
readonly BIN_DIR="$HOME/.local/bin"
readonly SCRIPTS_DIR="$DOTFILES_DIR/scripts"

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[0;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m' # No Color

# Flags
FORCE_OVERWRITE=false
SKIP_BACKUP=false
SKIP_CONFIRMATION=false
DRY_RUN=false

# Initialize logging
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting scripts deployment - $(date)" >> "$LOG_FILE"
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
    
    # Check if scripts directory exists
    if [[ ! -d "$SCRIPTS_DIR" ]]; then
        log_error "Scripts directory not found: $SCRIPTS_DIR"
        exit 1
    fi
    log_success "Scripts directory found: $SCRIPTS_DIR"
    
    # Create bin directory if it doesn't exist
    if [[ ! -d "$BIN_DIR" ]]; then
        mkdir -p "$BIN_DIR"
        log_success "Created bin directory: $BIN_DIR"
    else
        log_success "Bin directory exists: $BIN_DIR"
    fi
    
    log_success "Prerequisites check passed"
}

# Create backup of existing script
backup_existing() {
    local target="$1"
    local backup_dir="$HOME/.local/bin-backups/$(date +%Y%m%d_%H%M%S)"
    
    if [[ "$SKIP_BACKUP" == "true" ]]; then
        return 0
    fi
    
    if [[ -e "$target" ]]; then
        log_info "Creating backup of existing: $(basename "$target")"
        mkdir -p "$backup_dir"
        
        if cp -r "$target" "$backup_dir/"; then
            log_success "Backed up to: $backup_dir/$(basename "$target")"
            return 0
        else
            log_error "Failed to create backup"
            return 1
        fi
    fi
    
    return 0
}

# Deploy a single script
deploy_script() {
    local script_path="$1"
    local script_name="$2"
    local target_path="$BIN_DIR/$script_name"
    
    # Check if source exists and is executable
    if [[ ! -f "$script_path" ]]; then
        log_warning "Source not found, skipping: $script_path"
        return 0
    fi
    
    if [[ ! -x "$script_path" ]]; then
        log_warning "Source not executable, skipping: $script_path"
        return 0
    fi
    
    log_info "Deploying: $script_name"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would link: $script_path → $target_path"
        return 0
    fi
    
    # Handle existing script
    if [[ -L "$target_path" ]]; then
        # It's already a symlink
        local current_target
        current_target=$(readlink "$target_path")
        if [[ "$current_target" == "$script_path" ]]; then
            log_success "Already linked correctly: $script_name"
            return 0
        else
            log_warning "Symlink exists but points to different location: $current_target"
            if [[ "$FORCE_OVERWRITE" == "true" ]]; then
                rm "$target_path"
                log_info "Removed existing symlink"
            else
                if [[ "$SKIP_CONFIRMATION" != "true" ]]; then
                    read -p "Replace existing symlink for $script_name? (y/N): " -r
                    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                        log_info "Skipped: $script_name"
                        return 0
                    fi
                fi
                rm "$target_path"
            fi
        fi
    elif [[ -e "$target_path" ]]; then
        # It's a regular file
        log_warning "Existing script found: $script_name"
        
        if [[ "$FORCE_OVERWRITE" == "true" ]]; then
            backup_existing "$target_path"
            rm -f "$target_path"
            log_info "Removed existing script"
        else
            if [[ "$SKIP_CONFIRMATION" != "true" ]]; then
                read -p "Backup and replace existing $script_name? (y/N): " -r
                if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                    log_info "Skipped: $script_name"
                    return 0
                fi
            fi
            backup_existing "$target_path"
            rm -f "$target_path"
        fi
    fi
    
    # Create the symlink
    if ln -sf "$script_path" "$target_path"; then
        log_success "Linked: $script_name"
    else
        log_error "Failed to link: $script_name"
        return 1
    fi
    
    return 0
}

# Get list of scripts to deploy
get_scripts_to_deploy() {
    declare -A scripts=(
        # Git scripts
        ["$SCRIPTS_DIR/git/ai-commit.sh"]="ai-commit"
        ["$SCRIPTS_DIR/git/claude-dotfiles.fish"]="claude-dotfiles"
        
        # Backup scripts
        ["$SCRIPTS_DIR/backup/brave-backup-restore.sh"]="brave-backup-restore"
        
        # Cleanup scripts
        ["$SCRIPTS_DIR/cleanup/repository-cleanup.fish"]="repository-cleanup"
        
        # Media scripts
        ["$SCRIPTS_DIR/media/organize_media.fish"]="organize-media"
        ["$SCRIPTS_DIR/media/vaapi_convert.fish"]="vaapi-convert"
        
        # Theming scripts
        ["$SCRIPTS_DIR/theming/dynamic_theme_switcher.sh"]="dynamic-theme-switcher"
        ["$SCRIPTS_DIR/theming/wallpaper_manager.sh"]="wallpaper-manager"
        ["$SCRIPTS_DIR/theming/gpu_temp_monitor.sh"]="gpu-temp-monitor"
        ["$SCRIPTS_DIR/theming/gpu_usage_monitor.sh"]="gpu-usage-monitor"
        ["$SCRIPTS_DIR/theming/gpu_vram_monitor.sh"]="gpu-vram-monitor"
        ["$SCRIPTS_DIR/theming/gpu_fan_monitor.sh"]="gpu-fan-monitor"
        ["$SCRIPTS_DIR/theming/gpu_power_monitor.sh"]="gpu-power-monitor"
        
        # AI scripts (main ones)
        ["$SCRIPTS_DIR/ai/ai-health.fish"]="ai-health"
    )
    
    for script_path in "${!scripts[@]}"; do
        echo "$script_path:${scripts[$script_path]}"
    done
}

# Show deployment summary
show_summary() {
    log_section "Scripts Deployment Summary"
    
    readarray -t script_list < <(get_scripts_to_deploy)
    local total_scripts=${#script_list[@]}
    
    log_info "Scripts to deploy: $total_scripts"
    log_info "Target directory: $BIN_DIR"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN MODE - No changes will be made"
    fi
    
    echo
    log_info "Scripts to be deployed:"
    for script_entry in "${script_list[@]}"; do
        local script_path="${script_entry%:*}"
        local script_name="${script_entry#*:}"
        if [[ -f "$script_path" && -x "$script_path" ]]; then
            echo "  ✓ $script_name ← $script_path"
        else
            echo "  ✗ $script_name ← $script_path (missing or not executable)"
        fi
    done
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo
        read -p "Continue with deployment? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Deployment cancelled by user"
            exit 0
        fi
    fi
}

# Show usage
show_usage() {
    cat << EOF
Usage: $SCRIPT_NAME [OPTIONS]

Deploy executable scripts by creating symlinks to ~/.local/bin.

OPTIONS:
    -h, --help              Show this help message
    -n, --dry-run           Show what would be deployed without deploying
    -f, --force             Force overwrite existing scripts
    -y, --yes               Skip confirmation prompts
    --no-backup             Skip creating backups of existing scripts
    --log-dir DIR           Custom log directory (default: ~/dotfiles/logs)
    --dotfiles-dir DIR      Custom dotfiles directory (default: auto-detect)

DESCRIPTION:
    This script deploys executable scripts by creating symlinks from ~/.local/bin/*
    to scripts in the dotfiles directory. It handles existing scripts gracefully
    by offering backup options and conflict resolution.

SCRIPTS DEPLOYED:
    • Git: ai-commit, claude-dotfiles
    • Backup: brave-backup-restore
    • Cleanup: repository-cleanup
    • Media: organize-media, vaapi-convert
    • Theming: dynamic-theme-switcher, wallpaper-manager, gpu monitors
    • AI: ai-health

SAFETY FEATURES:
    • Automatic backups of existing scripts
    • Symlink validation and repair
    • Dry run mode for testing
    • Only deploys executable files

EXAMPLES:
    $SCRIPT_NAME                    # Deploy with confirmations
    $SCRIPT_NAME -f -y              # Force deploy without confirmations
    $SCRIPT_NAME -n                 # Dry run to see what would be deployed
    $SCRIPT_NAME --no-backup        # Deploy without creating backups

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
            -f|--force)
                FORCE_OVERWRITE=true
                shift
                ;;
            -y|--yes)
                SKIP_CONFIRMATION=true
                shift
                ;;
            --no-backup)
                SKIP_BACKUP=true
                shift
                ;;
            --log-dir)
                if [[ -n "${2:-}" ]]; then
                    LOG_DIR="$2"
                    LOG_FILE="${LOG_DIR}/deploy-scripts_$(date +%Y%m%d_%H%M%S).log"
                    shift 2
                else
                    log_error "--log-dir requires a directory path"
                    exit 1
                fi
                ;;
            --dotfiles-dir)
                if [[ -n "${2:-}" ]]; then
                    DOTFILES_DIR="$2"
                    SCRIPTS_DIR="$DOTFILES_DIR/scripts"
                    shift 2
                else
                    log_error "--dotfiles-dir requires a directory path"
                    exit 1
                fi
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
    
    echo "=== Scripts Deployment ==="
    echo "Log file: $LOG_FILE"
    echo "Dotfiles directory: $DOTFILES_DIR"
    echo "Scripts directory: $SCRIPTS_DIR"
    echo "Target bin directory: $BIN_DIR"
    echo
    
    check_prerequisites
    show_summary
    
    echo
    log_info "Starting scripts deployment..."
    
    # Deploy scripts
    log_section "Deploying Scripts"
    readarray -t script_list < <(get_scripts_to_deploy)
    local deployed_count=0
    local failed_count=0
    local skipped_count=0
    
    for script_entry in "${script_list[@]}"; do
        local script_path="${script_entry%:*}"
        local script_name="${script_entry#*:}"
        
        if [[ ! -f "$script_path" ]]; then
            log_warning "Script not found: $script_path"
            skipped_count=$((skipped_count + 1))
            continue
        fi
        
        if deploy_script "$script_path" "$script_name"; then
            deployed_count=$((deployed_count + 1))
        else
            failed_count=$((failed_count + 1))
        fi
    done
    
    echo
    if [[ "$DRY_RUN" == "true" ]]; then
        log_success "Dry run completed - no changes were made"
    else
        log_success "Scripts deployment completed!"
        log_info "Successfully deployed: $deployed_count scripts"
        if [[ $skipped_count -gt 0 ]]; then
            log_warning "Skipped: $skipped_count scripts (missing or not executable)"
        fi
        if [[ $failed_count -gt 0 ]]; then
            log_warning "Failed: $failed_count scripts"
        fi
    fi
    
    echo "Log file: $LOG_FILE"
    
    if [[ "$SKIP_BACKUP" != "true" && "$DRY_RUN" != "true" ]]; then
        echo
        log_info "Backups are stored in: ~/.local/bin-backups/"
    fi
    
    echo
    log_info "Make sure ~/.local/bin is in your PATH:"
    log_info "  export PATH=\"\$HOME/.local/bin:\$PATH\""
}

# Run main function
main "$@"