#!/bin/bash

# Fedora Ollama Setup Script
# Installs and configures the Ollama AI platform.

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

This script sets up the Ollama AI platform for local LLM usage.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be done without making changes
    --yes               Skip confirmation prompts
    --help, -h          Show this help message

EOF
}

# Install Ollama
install_ollama() {
    log_section "Installing Ollama"

    if command -v ollama &>/dev/null; then
        log_success "Ollama is already installed."
        return 0
    fi

    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would install Ollama using the official script."
        return 0
    fi

    log_info "Installing Ollama from official installation script..."
    if curl -fsSL https://ollama.com/install.sh | sh; then
        log_success "Ollama installed successfully."
    else
        log_error "Failed to install Ollama."
        return 1
    fi
}

# Pull initial models
pull_models() {
    log_section "Pulling Initial AI Models"

    local models_to_pull=(
        "codellama:7b-instruct"
        "llama3:8b-instruct-q5_K_M"
        "nomic-embed-text"
    )

    if ! command -v ollama &>/dev/null; then
        log_error "Ollama command not found. Cannot pull models."
        return 1
    fi

    for model in "${models_to_pull[@]}"; do
        log_info "Pulling model: $model (this may take a while)..."
        if [[ "$DRY_RUN" == "true" ]]; then
            log_info "[DRY RUN] Would pull model: $model"
            continue
        fi

        if ollama pull "$model"; then
            log_success "Model $model pulled successfully."
        else
            log_warning "Failed to pull model: $model. Continuing..."
        fi
    done
}

verify_ollama() {
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi

    log_section "Verifying Ollama Installation"

    if ! command -v ollama &>/dev/null; then
        log_error "Ollama command not found."
        return 1
    fi

    if systemctl is-active --quiet ollama 2>/dev/null; then
        log_success "Ollama service is running."
    else
        log_warning "Ollama service is not running. Attempting to start..."
        sudo systemctl start ollama
        if systemctl is-active --quiet ollama; then
            log_success "Ollama service started successfully."
        else
            log_error "Failed to start Ollama service."
        fi
    fi

    log_info "Checking for installed models..."
    ollama list
}

main() {
    parse_args "$@"
    init_logging

    log_section "Fedora Ollama Setup"
    log_info "Setting up Ollama AI platform for local LLM usage"
    log_info "Log file: $LOG_FILE"

    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo ""
        log_info "This will install Ollama and download several large AI models."
        read -p "Continue with Ollama setup? (Y/n): " -r
        echo
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            log_info "Setup cancelled by user."
            exit 0
        fi
    fi

    install_ollama
    pull_models
    verify_ollama

    echo ""
    log_success "🤖 Ollama setup completed!"
    log_info "AI platform is now configured. Use 'ollama list' to see your models."

    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Dry run completed - no changes were made"
    fi

    log_info "Check the log file for details: $LOG_FILE"
}

main "$@"
