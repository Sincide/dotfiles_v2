#!/bin/bash

# Fedora System Optimization Script
# Applies various system tweaks for better performance and resource management.

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-system-optimization_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora system optimization - $(date)" >> "$LOG_FILE"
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
Fedora System Optimization Script

This script applies system optimizations for better performance.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Optimizations applied:
    • DNF configuration improvements
    • System limits adjustments
    • Performance tweaks (sysctl)
    • System cleanup (cache, logs, orphans)

EOF
}

# Optimize DNF configuration
optimize_dnf() {
    log_section "Optimizing DNF Configuration"
    
    local dnf_conf="/etc/dnf/dnf.conf"
    local dnf_optimizations=(
        "max_parallel_downloads=10"
        "fastestmirror=True"
        "deltarpm=True"
        "keepcache=True"
    )
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would optimize DNF configuration in $dnf_conf"
        for opt in "${dnf_optimizations[@]}"; do
            echo "  • $opt"
        done
        return 0
    fi
    
    log_info "Adding DNF optimizations to $dnf_conf..."
    
    for optimization in "${dnf_optimizations[@]}"; do
        local key=$(echo "$optimization" | cut -d'=' -f1)
        
        if grep -q "^$key=" "$dnf_conf" 2>/dev/null; then
            log_info "'$key' is already configured. Skipping."
        else
            log_info "Adding: $optimization"
            echo "$optimization" | sudo tee -a "$dnf_conf" >/dev/null
        fi
    done
    
    log_success "DNF configuration optimized"
}

# Adjust system limits for better performance
optimize_system_limits() {
    log_section "Optimizing System Limits"
    
    local limits_conf="/etc/security/limits.d/99-custom.conf"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would create system limits configuration at $limits_conf"
        return 0
    fi
    
    if [[ -f "$limits_conf" ]]; then
        log_success "Custom limits configuration already exists. Skipping."
        return 0
    fi
    
    log_info "Creating custom system limits configuration..."
    
    sudo tee "$limits_conf" > /dev/null << 'EOF'
# Custom system limits for better performance
# Increase file descriptor limits for all users
* soft nofile 65536
* hard nofile 65536

# Increase process limits for all users
* soft nproc 32768
* hard nproc 32768
EOF
    
    log_success "System limits configuration created at $limits_conf"
    log_info "Limits will take effect after the next login."
}

# Apply performance tweaks via sysctl
apply_performance_tweaks() {
    log_section "Applying Performance Tweaks (sysctl)"
    
    local sysctl_conf="/etc/sysctl.d/99-performance.conf"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would apply performance tweaks via $sysctl_conf"
        return 0
    fi
    
    if [[ -f "$sysctl_conf" ]]; then
        log_success "Performance tweaks already exist. Skipping."
        return 0
    fi
    
    log_info "Creating performance tweaks configuration..."
    
    sudo tee "$sysctl_conf" > /dev/null << 'EOF'
# Performance tweaks for desktop usage
# Reduce swappiness for better responsiveness on systems with enough RAM
vm.swappiness=10

# Improve file system cache management
vm.dirty_ratio=15
vm.dirty_background_ratio=5

# Network performance enhancements
net.core.netdev_max_backlog=5000
net.core.rmem_max=16777216
net.core.wmem_max=16777216

# Enable kernel sysrq for debugging
kernel.sysrq=1
EOF
    
    log_success "Performance tweaks configuration created at $sysctl_conf"
    log_info "Applying tweaks now..."
    sudo sysctl --system
    log_success "Tweaks applied. They will persist after reboot."
}

# Clean up system cache, logs, and orphaned packages
cleanup_system() {
    log_section "Cleaning Up System"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would perform system cleanup (DNF cache, journal logs, orphans)"
        return 0
    fi
    
    log_info "Cleaning DNF cache..."
    sudo dnf clean all
    log_success "DNF cache cleaned."
    
    log_info "Cleaning old journal logs (older than 1 week)..."
    sudo journalctl --vacuum-time=1week
    log_success "Old journal logs cleaned."
    
    log_info "Removing orphaned packages..."
    local orphans
    readarray -t orphans < <(dnf repoquery --unneeded --quiet 2>/dev/null)
    
    if [[ ${#orphans[@]} -gt 0 ]]; then
        log_warning "Found ${#orphans[@]} orphaned packages to remove."
        if [[ "$SKIP_CONFIRMATION" == "true" ]]; then
            sudo dnf remove -y "${orphans[@]}"
            log_success "Orphaned packages removed."
        else
            echo "Orphans: ${orphans[*]}"
            read -p "Do you want to remove them? [Y/n]: " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Nn]$ ]]; then
                sudo dnf remove -y "${orphans[@]}"
                log_success "Orphaned packages removed."
            else
                log_info "Skipping removal of orphaned packages."
            fi
        fi
    else
        log_success "No orphaned packages found."
    fi
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora System Optimization"
    log_info "Applying system optimizations for better performance"
    log_info "Log file: $LOG_FILE"
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will apply system optimizations to improve performance."
        log_info "Some changes require a reboot to take full effect."
        read -p "Continue with system optimization? (Y/n): " -r
        echo
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            log_info "Optimization cancelled by user"
            exit 0
        fi
    fi
    
    optimize_dnf
    optimize_system_limits
    apply_performance_tweaks
    cleanup_system
    
    echo ""
    log_success "⚡ System optimization completed!"
    log_info "System performance has been optimized."
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    else
        log_warning "Consider rebooting to apply all optimizations."
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"
