#!/bin/bash

# Fedora Ollama Setup Script
# Based on existing 08-setup-ollama.sh for Arch

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-ollama-setup_$(date +%Y%m%d_%H%M%S).log"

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
    echo "Starting Fedora Ollama setup - $(date)" >> "$LOG_FILE"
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
Fedora Ollama Setup Script

This script sets up Ollama AI platform for local LLM usage.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

Setup includes:
    • Ollama installation
    • Service configuration
    • Initial model download
    • Integration with dotfiles AI scripts

EOF
}

# Setup Ollama using the existing script
setup_ollama() {
    log_section "Setting Up Ollama AI Platform"
    
    local original_ollama_script="${DOTFILES_DIR}/scripts/setup/08-setup-ollama.sh"
    
    if [[ ! -f "$original_ollama_script" ]]; then
        log_error "Original Ollama script not found: $original_ollama_script"
        exit 1
    fi
    
    if [[ ! -x "$original_ollama_script" ]]; then
        chmod +x "$original_ollama_script"
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would execute Ollama setup"
        return 0
    fi
    
    log_info "Running Ollama setup script..."
    
    # Prepare arguments
    local ollama_args=()
    [[ "$SKIP_CONFIRMATION" == "true" ]] && ollama_args+=("--yes")
    
    if "$original_ollama_script" "${ollama_args[@]}"; then
        log_success "Ollama setup completed successfully"
    else
        log_error "Ollama setup failed"
        return 1
    fi
}

# Verify Ollama installation
verify_ollama() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi
    
    log_section "Verifying Ollama Installation"
    
    # Check if ollama command is available
    if command -v ollama &>/dev/null; then
        log_success "Ollama command is available"
    else
        log_error "Ollama command not found"
        return 1
    fi
    
    # Check if ollama service is running
    if systemctl is-active --quiet ollama 2>/dev/null; then
        log_success "Ollama service is running (system)"
    elif systemctl --user is-active --quiet ollama 2>/dev/null; then
        log_success "Ollama service is running (user)"
    else
        log_warning "Ollama service is not running"
    fi
    
    # Check for available models
    log_info "Checking for installed models..."
    if ollama list 2>/dev/null | grep -q ":"; then
        log_success "Models are installed:"
        ollama list 2>/dev/null | tail -n +2 | while read -r line; do
            echo "  • $line"
        done
    else
        log_warning "No models installed yet"
        log_info "You can install models with: ollama pull <model-name>"
    fi
    
    # Check AI health script
    local ai_health_script="${DOTFILES_DIR}/scripts/ai/ai-health.fish"
    if [[ -f "$ai_health_script" ]]; then
        log_success "AI health monitoring script is available"
    else
        log_warning "AI health monitoring script not found"
    fi
}

main() {
    parse_args "$@"
    init_logging
    
    log_section "Fedora Ollama Setup"
    log_info "Setting up Ollama AI platform for local LLM usage"
    log_info "Log file: $LOG_FILE"
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will set up Ollama AI platform with local LLM support"
        log_info "This may download and install AI models (large files)"
        read -p "Continue with Ollama setup? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Setup cancelled by user"
            exit 0
        fi
    fi
    
    setup_ollama
    verify_ollama
    
    echo ""
    log_success "🤖 Ollama setup completed!"
    log_info "AI platform is now configured for local LLM usage"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    fi
    
    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"