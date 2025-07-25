#!/bin/bash

# Fedora System Optimization Script
# Based on existing 15-system-optimization.sh for Arch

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
    • Performance tweaks
    • Cleanup tasks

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
        log_info "[DRY RUN] Would optimize DNF configuration"
        for opt in "${dnf_optimizations[@]}"; do
            echo "  • $opt"
        done
        return 0
    fi
    
    log_info "Adding DNF optimizations to $dnf_conf..."
    
    for optimization in "${dnf_optimizations[@]}"; do
        local key=$(echo "$optimization" | cut -d'=' -f1)
        
        # Check if the setting already exists
        if grep -q "^$key=" "$dnf_conf" 2>/dev/null; then
            log_info "$key is already configured"
        else
            log_info "Adding: $optimization"
            echo "$optimization" | sudo tee -a "$dnf_conf" >/dev/null
        fi
    done
    
    log_success "DNF configuration optimized"
}

# Adjust system limits
optimize_system_limits() {
    log_section "Optimizing System Limits"
    
    local limits_conf="/etc/security/limits.d/99-custom.conf"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would create system limits configuration"
        return 0
    fi
    
    if [[ -f "$limits_conf" ]]; then
        log_success "Custom limits configuration already exists"
        return 0
    fi
    
    log_info "Creating custom system limits configuration..."
    
    sudo tee "$limits_conf" > /dev/null << 'EOF'
# Custom system limits for better performance
# Increase file descriptor limits
* soft nofile 65536
* hard nofile 65536

# Increase process limits
* soft nproc 32768
* hard nproc 32768
EOF
    
    log_success "System limits configuration created"
    log_info "Limits will take effect after next login"
}

# Apply performance tweaks
apply_performance_tweaks() {
    log_section "Applying Performance Tweaks"
    
    local sysctl_conf="/etc/sysctl.d/99-performance.conf"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would apply performance tweaks"
        return 0
    fi
    
    if [[ -f "$sysctl_conf" ]]; then
        log_success "Performance tweaks already applied"
        return 0
    fi
    
    log_info "Creating performance tweaks configuration..."
    
    sudo tee "$sysctl_conf" > /dev/null << 'EOF'
# Performance tweaks for desktop usage
# Reduce swappiness for better responsiveness
vm.swappiness=10

# Improve file system performance
vm.dirty_ratio=15
vm.dirty_background_ratio=5

# Network performance
net.core.netdev_max_backlog=5000
net.core.rmem_max=16777216
net.core.wmem_max=16777216

# Kernel performance
kernel.sysrq=1
EOF
    
    log_success "Performance tweaks configuration created"
    log_info "Tweaks will take effect after reboot or manual sysctl reload"
}

# Clean up system
cleanup_system() {
    log_section "Cleaning Up System"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would perform system cleanup"
        return 0
    fi
    
    # Clean DNF cache
    log_info "Cleaning DNF cache..."
    if sudo dnf clean all; then
        log_success "DNF cache cleaned"
    else
        log_warning "Failed to clean DNF cache"
    fi
    
    # Clean journal logs older than 1 week
    log_info "Cleaning old journal logs..."
    if sudo journalctl --vacuum-time=1week; then
        log_success "Old journal logs cleaned"
    else
        log_warning "Failed to clean journal logs"
    fi
    
    # Remove orphaned packages
    log_info "Checking for orphaned packages..."
    local orphaned_count
    orphaned_count=$(dnf leaves 2>/dev/null | wc -l || echo "0")
    
    if [[ $orphaned_count -gt 0 ]]; then
        log_info "Found $orphaned_count potentially orphaned packages"
        if [[ "$SKIP_CONFIRMATION" == "true" ]]; then
            dnf leaves | sudo xargs dnf remove -y 2>/dev/null || true
            log_success "Orphaned packages removed"
        else
            log_info "Run 'dnf leaves' to see orphaned packages"
            log_info "Remove with: dnf leaves | sudo xargs dnf remove"
        fi
    else
        log_success "No orphaned packages found"
    fi
}

# Verify optimizations
verify_optimizations() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi
    
    log_section "Verifying Optimizations"
    
    # Check DNF configuration
    if grep -q "max_parallel_downloads" /etc/dnf/dnf.conf 2>/dev/null; then
        log_success "DNF optimizations are active"
    else
        log_warning "DNF optimizations not found"
    fi
    
    # Check system limits
    if [[ -f "/etc/security/limits.d/99-custom.conf" ]]; then
        log_success "Custom system limits are configured"
    else
        log_warning "Custom system limits not configured"
    fi
    
    # Check performance tweaks
    if [[ -f "/etc/sysctl.d/99-performance.conf" ]]; then
        log_success "Performance tweaks are configured"
    else
        log_warning "Performance tweaks not configured"
    fi
    
    # Show current system info
    log_info "Current system status:"
    log_info "  Memory: $(free -h | awk 'NR==2{printf "%.1fGB/%.1fGB (%.0f%%)", $3/1024/1024, $2/1024/1024, $3*100/$2}')"
    log_info "  Disk: $(df -h / | awk 'NR==2{printf "%s/%s (%s)", $3, $2, $5}')"
    log_info "  Load: $(uptime | awk -F'load average:' '{print $2}')"
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora System Optimization"
    log_info "Applying system optimizations for better performance"
    log_info "Log file: $LOG_FILE"
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will apply system optimizations to improve performance"
        log_info "Some changes require a reboot to take effect"
        read -p "Continue with system optimization? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Optimization cancelled by user"
            exit 0
        fi
    fi
    
    optimize_dnf
    optimize_system_limits
    apply_performance_tweaks
    cleanup_system
    verify_optimizations
    
    echo ""
    log_success "⚡ System optimization completed!"
    log_info "System performance has been optimized"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    else
        log_warning "Consider rebooting to apply all optimizations"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"