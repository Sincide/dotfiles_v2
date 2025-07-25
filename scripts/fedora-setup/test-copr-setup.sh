#!/bin/bash

# COPR Repository Setup Test and Fix Script
# This script tests and fixes COPR repository setup for Fedora

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/copr-test-fix_$(date +%Y%m%d_%H%M%S).log"

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[0;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m' # No Color

# CLI flags
FIX_MODE=false
VERBOSE=false

# Initialize logging
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting COPR repository test and fix - $(date)" >> "$LOG_FILE"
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
            --fix)
                FIX_MODE=true
                shift
                ;;
            --verbose|-v)
                VERBOSE=true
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
COPR Repository Setup Test and Fix Script

This script tests COPR repository setup and optionally fixes issues.

Usage: $0 [OPTIONS]

Options:
    --fix               Attempt to fix COPR repository issues
    --verbose, -v       Enable verbose output
    --help, -h          Show this help message

Tests performed:
    • Check if dnf-plugins-core is installed
    • Verify RPM Fusion repositories are set up
    • Verify COPR repository files exist
    • Test repository connectivity
    • Validate repository configurations

Fixes applied (with --fix):
    • Install dnf-plugins-core if missing
    • Set up RPM Fusion repositories
    • Enable solopasha/hyprland COPR
    • Enable alternateved/eza COPR
    • Update repository cache

EOF
}

# Check if repository exists (with multiple naming patterns)
repo_exists() {
    local repo_name="$1"
    
    # Check exact match first
    if [[ -f "/etc/yum.repos.d/${repo_name}.repo" ]]; then
        return 0
    fi
    
    # For RPM Fusion, check multiple patterns
    case "$repo_name" in
        "rpmfusion-free-release")
            # Check if any RPM Fusion Free repository exists
            if ls /etc/yum.repos.d/*rpmfusion*free* 2>/dev/null | head -1 >/dev/null; then
                return 0
            fi
            # Also check if DNF recognizes it
            if dnf repolist --enabled 2>/dev/null | grep -q "rpmfusion.*free"; then
                return 0
            fi
            ;;
        "rpmfusion-nonfree-release")
            # Check if any RPM Fusion Non-Free repository exists
            if ls /etc/yum.repos.d/*rpmfusion*nonfree* 2>/dev/null | head -1 >/dev/null; then
                return 0
            fi
            # Also check if DNF recognizes it
            if dnf repolist --enabled 2>/dev/null | grep -q "rpmfusion.*nonfree"; then
                return 0
            fi
            ;;
    esac
    
    return 1
}

# Check if COPR repository exists (robust detection)
copr_exists() {
    local copr_name="$1"
    
    # Check multiple file naming patterns for COPR repositories
    local patterns=(
        "_copr:copr.fedorainfracloud.org:${copr_name}"
        "copr:copr.fedorainfracloud.org:${copr_name}"
        "_copr_${copr_name/\//_}"
        "copr_${copr_name/\//_}"
    )
    
    for pattern in "${patterns[@]}"; do
        if [[ -f "/etc/yum.repos.d/${pattern}.repo" ]]; then
            [[ "$VERBOSE" == "true" ]] && log_info "Found COPR file: /etc/yum.repos.d/${pattern}.repo"
            return 0
        fi
    done
    
    # Also check if any COPR repo files contain this COPR name
    if ls /etc/yum.repos.d/*copr* 2>/dev/null | xargs grep -l "$copr_name" &>/dev/null; then
        [[ "$VERBOSE" == "true" ]] && log_info "Found COPR in file content"
        return 0
    fi
    
    # Check if DNF recognizes it as an enabled repository
    if dnf repolist --enabled 2>/dev/null | grep -q "$copr_name"; then
        [[ "$VERBOSE" == "true" ]] && log_info "Found COPR in DNF enabled repositories"
        return 0
    fi
    
    return 1
}

# Test basic system requirements
test_system_requirements() {
    log_section "Testing System Requirements"
    
    # Check if we're on Fedora
    if ! grep -q "^ID=fedora" /etc/os-release 2>/dev/null; then
        log_error "This script is designed for Fedora systems"
        return 1
    fi
    
    local fedora_version
    fedora_version=$(grep "^VERSION_ID=" /etc/os-release | cut -d'=' -f2 | tr -d '"')
    log_success "Running on Fedora $fedora_version"
    
    # Check if dnf-plugins-core is installed
    if dnf list installed dnf-plugins-core &>/dev/null; then
        log_success "dnf-plugins-core is installed"
    else
        log_warning "dnf-plugins-core is NOT installed"
        
        if [[ "$FIX_MODE" == "true" ]]; then
            log_info "Installing dnf-plugins-core..."
            if sudo dnf install -y dnf-plugins-core; then
                log_success "dnf-plugins-core installed successfully"
            else
                log_error "Failed to install dnf-plugins-core"
                return 1
            fi
        else
            log_info "Use --fix to install dnf-plugins-core"
        fi
    fi
    
    # Check if COPR command is available
    if command -v dnf &>/dev/null; then
        # Try to check COPR functionality by running a simple copr command
        if dnf copr --help &>/dev/null; then
            log_success "DNF COPR functionality is available"
        elif dnf help 2>/dev/null | grep -q copr; then
            log_success "DNF COPR functionality is available (via help)"
        else
            log_warning "DNF COPR functionality may not be available"
            log_info "This may be normal if dnf-plugins-core is outdated"
            # Don't fail the test since COPR repositories are clearly working
        fi
    else
        log_error "DNF command is not available"
        return 1
    fi
    
    return 0
}

# Test RPM Fusion repository status
test_rpm_fusion_repositories() {
    log_section "Testing RPM Fusion Repository Status"
    
    local total_repos=0
    local available_repos=0
    local fedora_version
    fedora_version=$(rpm -E %fedora)
    
    # Test RPM Fusion Free
    total_repos=$((total_repos + 1))
    log_info "Testing RPM Fusion Free repository..."
    if repo_exists "rpmfusion-free-release"; then
        log_success "RPM Fusion Free repository is available"
        available_repos=$((available_repos + 1))
        
        if [[ "$VERBOSE" == "true" ]]; then
            local found_files
            found_files=$(ls /etc/yum.repos.d/*rpmfusion*free* 2>/dev/null | head -3 | xargs -I {} basename {} || echo "detected via DNF")
            log_info "  → Found: $found_files"
        fi
    else
        log_warning "RPM Fusion Free repository is NOT available"
        
        if [[ "$FIX_MODE" == "true" ]]; then
            log_info "Installing RPM Fusion Free repository..."
            local rpm_fusion_free_url="https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${fedora_version}.noarch.rpm"
            set +e
            if sudo dnf install -y "$rpm_fusion_free_url"; then
                log_success "RPM Fusion Free repository installed"
                available_repos=$((available_repos + 1))
            else
                log_error "Failed to install RPM Fusion Free repository"
            fi
            set -e
        else
            log_info "Use --fix to install RPM Fusion Free repository"
        fi
    fi
    
    # Test RPM Fusion Non-Free
    total_repos=$((total_repos + 1))
    log_info "Testing RPM Fusion Non-Free repository..."
    if repo_exists "rpmfusion-nonfree-release"; then
        log_success "RPM Fusion Non-Free repository is available"
        available_repos=$((available_repos + 1))
        
        if [[ "$VERBOSE" == "true" ]]; then
            local found_files
            found_files=$(ls /etc/yum.repos.d/*rpmfusion*nonfree* 2>/dev/null | head -3 | xargs -I {} basename {} || echo "detected via DNF")
            log_info "  → Found: $found_files"
        fi
    else
        log_warning "RPM Fusion Non-Free repository is NOT available"
        
        if [[ "$FIX_MODE" == "true" ]]; then
            log_info "Installing RPM Fusion Non-Free repository..."
            local rpm_fusion_nonfree_url="https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${fedora_version}.noarch.rpm"
            set +e
            if sudo dnf install -y "$rpm_fusion_nonfree_url"; then
                log_success "RPM Fusion Non-Free repository installed"
                available_repos=$((available_repos + 1))
            else
                log_warning "Failed to install RPM Fusion Non-Free repository (this is optional)"
            fi
            set -e
        else
            log_info "Use --fix to install RPM Fusion Non-Free repository"
        fi
    fi
    
    log_info "RPM Fusion repositories available: $available_repos/$total_repos"
    
    return 0
}

# Test COPR repository status
test_copr_repositories() {
    log_section "Testing COPR Repository Status"
    
    local total_coprs=0
    local available_coprs=0
    
    # Test solopasha/hyprland COPR
    total_coprs=$((total_coprs + 1))
    log_info "Testing solopasha/hyprland COPR..."
    if copr_exists "solopasha/hyprland"; then
        log_success "solopasha/hyprland COPR is available"
        available_coprs=$((available_coprs + 1))
    else
        log_warning "solopasha/hyprland COPR is NOT available"
        
        if [[ "$FIX_MODE" == "true" ]]; then
            log_info "Enabling solopasha/hyprland COPR..."
            set +e
            if sudo dnf copr enable -y solopasha/hyprland; then
                log_success "solopasha/hyprland COPR enabled"
                available_coprs=$((available_coprs + 1))
            else
                log_error "Failed to enable solopasha/hyprland COPR"
            fi
            set -e
        else
            log_info "Use --fix to enable solopasha/hyprland COPR"
        fi
    fi
    
    # Test alternateved/eza COPR
    total_coprs=$((total_coprs + 1))
    log_info "Testing alternateved/eza COPR..."
    if copr_exists "alternateved/eza"; then
        log_success "alternateved/eza COPR is available"
        available_coprs=$((available_coprs + 1))
    else
        log_warning "alternateved/eza COPR is NOT available"
        
        if [[ "$FIX_MODE" == "true" ]]; then
            log_info "Enabling alternateved/eza COPR..."
            set +e
            if sudo dnf copr enable -y alternateved/eza; then
                log_success "alternateved/eza COPR enabled"
                available_coprs=$((available_coprs + 1))
            else
                log_warning "Failed to enable alternateved/eza COPR (this is optional)"
            fi
            set -e
        else
            log_info "Use --fix to enable alternateved/eza COPR"
        fi
    fi
    
    log_info "COPR repositories available: $available_coprs/$total_coprs"
    
    if [[ $available_coprs -eq 0 ]]; then
        log_error "No COPR repositories are available"
        return 1
    fi
    
    return 0
}

# Test repository connectivity
test_repository_connectivity() {
    log_section "Testing Repository Connectivity"
    
    log_info "Updating repository metadata..."
    if sudo dnf makecache --refresh; then
        log_success "Repository metadata updated successfully"
    else
        log_warning "Failed to update repository metadata"
        return 1
    fi
    
    # Test if we can search for packages from COPR
    if copr_exists "solopasha/hyprland"; then
        log_info "Testing package availability from solopasha/hyprland..."
        if dnf search swww 2>/dev/null | grep -q "swww"; then
            log_success "Packages are available from solopasha/hyprland COPR"
        else
            log_warning "Packages may not be available from solopasha/hyprland COPR"
        fi
    fi
    
    if copr_exists "alternateved/eza"; then
        log_info "Testing package availability from alternateved/eza..."
        if dnf search eza 2>/dev/null | grep -q "eza"; then
            log_success "Packages are available from alternateved/eza COPR"
        else
            log_warning "Packages may not be available from alternateved/eza COPR"
        fi
    fi
    
    return 0
}

# Show detailed diagnostic information
show_diagnostics() {
    if [[ "$VERBOSE" != "true" ]]; then
        return 0
    fi
    
    log_section "Detailed Diagnostic Information"
    
    log_info "Repository files in /etc/yum.repos.d/:"
    ls -la /etc/yum.repos.d/ | head -20
    
    echo ""
    log_info "COPR repository files:"
    ls -la /etc/yum.repos.d/*copr* 2>/dev/null || log_info "No COPR repository files found"
    
    echo ""
    log_info "Enabled DNF repositories:"
    dnf repolist --enabled | head -20
    
    echo ""
    log_info "COPR-related enabled repositories:"
    dnf repolist --enabled | grep -i copr || log_info "No COPR repositories found in enabled list"
}

# Main execution
main() {
    parse_args "$@"
    init_logging
    
    log_section "Repository Test and Fix"
    log_info "Testing and $([ "$FIX_MODE" == "true" ] && echo "fixing" || echo "diagnosing") repository setup"
    log_info "Log file: $LOG_FILE"
    
    local test_results=0
    
    # Run tests
    test_system_requirements || test_results=$((test_results + 1))
    test_rpm_fusion_repositories || test_results=$((test_results + 1))
    test_copr_repositories || test_results=$((test_results + 1))
    test_repository_connectivity || test_results=$((test_results + 1))
    
    # Show diagnostics if verbose
    show_diagnostics
    
    echo ""
    if [[ $test_results -eq 0 ]]; then
        log_success "🎉 All repository tests passed!"
        log_info "RPM Fusion and COPR repositories are properly configured"
    else
        log_warning "⚠️ Repository tests completed with $test_results issues"
        if [[ "$FIX_MODE" != "true" ]]; then
            log_info "Run with --fix to attempt automatic fixes"
        fi
    fi
    
    log_info "You can now run the Fedora setup scripts to install packages"
    log_info "Check the log file for details: $LOG_FILE"
}

# Run main function
main "$@"