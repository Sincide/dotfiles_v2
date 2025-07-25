#!/bin/bash

# Fedora User Groups Configuration Script
# Based on existing 13-setup-user-groups.sh for Arch

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-user-groups_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora user groups setup - $(date)" >> "$LOG_FILE"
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
Fedora User Groups Configuration Script

This script adds the current user to necessary groups for system functionality.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Groups configured:
    • wheel - Sudo access
    • docker - Docker management
    • libvirt - Virtualization management
    • audio - Audio device access
    • video - Video device access
    • input - Input device access

EOF
}

# Add user to required groups
setup_user_groups() {
    log_section "Configuring User Groups"
    
    local current_user="$USER"
    local required_groups=(
        "wheel:Sudo access"
        "docker:Docker management"
        "libvirt:Virtualization management"
        "audio:Audio device access"
        "video:Video device access"
        "input:Input device access"
    )
    
    log_info "Configuring groups for user: $current_user"
    
    for group_info in "${required_groups[@]}"; do
        IFS=':' read -r group description <<< "$group_info"
        
        # Check if group exists
        if ! getent group "$group" >/dev/null 2>&1; then
            log_warning "Group $group does not exist - skipping"
            continue
        fi
        
        # Check if user is already in group
        if groups "$current_user" | grep -q "\\b$group\\b"; then
            log_success "User is already in $group group ($description)"
            continue
        fi
        
        if [[ "$DRY_RUN" == "true" ]]; then
            log_info "[DRY RUN] Would add user to $group group ($description)"
            continue
        fi
        
        # Add user to group
        log_info "Adding user to $group group ($description)..."
        if sudo usermod -aG "$group" "$current_user"; then
            log_success "User added to $group group"
        else
            log_error "Failed to add user to $group group"
        fi
    done
}

# Verify group memberships
verify_groups() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi
    
    log_section "Verifying Group Memberships"
    
    local current_user="$USER"
    local user_groups
    user_groups=$(groups "$current_user")
    
    log_info "Current groups for $current_user: $user_groups"
    
    local important_groups=(
        "wheel:Sudo access - CRITICAL"
        "docker:Docker management"
        "audio:Audio device access"
        "video:Video device access"
    )
    
    local missing_groups=()
    
    for group_info in "${important_groups[@]}"; do
        IFS=':' read -r group description <<< "$group_info"
        
        if echo "$user_groups" | grep -q "\\b$group\\b"; then
            log_success "✓ $group ($description)"
        else
            log_warning "✗ $group ($description) - MISSING"
            missing_groups+=("$group")
        fi
    done
    
    if [[ ${#missing_groups[@]} -eq 0 ]]; then
        log_success "All important groups are configured"
    else
        log_warning "Missing groups: ${missing_groups[*]}"
        log_info "You may need to log out and back in for group changes to take effect"
    fi
}

# Create groups management function for fish shell
create_groups_function() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi
    
    log_section "Creating Groups Management Function"
    
    local functions_dir="$HOME/.config/fish/functions"
    local groups_function="$functions_dir/groups_info.fish"
    
    # Create fish functions directory if it doesn't exist
    if [[ ! -d "$functions_dir" ]]; then
        mkdir -p "$functions_dir"
        log_info "Created fish functions directory"
    fi
    
    # Create groups info function
    log_info "Creating groups_info function..."
    cat > "$groups_function" << 'EOF'
function groups_info
    switch $argv[1]
        case check
            echo "Current user groups:"
            groups
            echo ""
            echo "Important groups status:"
            
            set -l important_groups wheel docker libvirt audio video input
            for group in $important_groups
                if groups | grep -q "\b$group\b"
                    echo "  ✓ $group"
                else
                    echo "  ✗ $group (missing)"
                end
            end
        case add
            if test (count $argv) -ge 2
                set -l group $argv[2]
                echo "Adding current user to group: $group"
                sudo usermod -aG $group (whoami)
                echo "Group added. You may need to log out and back in."
            else
                echo "Usage: groups_info add <group-name>"
            end
        case '*'
            echo "Groups management commands:"
            echo "  groups_info check     - Show current group memberships"
            echo "  groups_info add <group> - Add current user to group"
            echo ""
            echo "Current groups: $(groups)"
    end
end
EOF
    
    log_success "Groups management function created"
    log_info "Use 'groups_info check' to verify group memberships"
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora User Groups Configuration"
    log_info "Adding user to necessary system groups"
    log_info "Log file: $LOG_FILE"
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will add your user to necessary system groups"
        log_info "You may need to log out and back in for changes to take effect"
        read -p "Continue with user groups configuration? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Configuration cancelled by user"
            exit 0
        fi
    fi
    
    setup_user_groups
    verify_groups
    create_groups_function
    
    echo ""
    log_success "👥 User groups configuration completed!"
    log_info "User has been added to necessary system groups"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    else
        log_warning "IMPORTANT: Log out and back in for group changes to take effect"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"