#!/bin/bash

# Ollama AI Platform Setup Script for Fedora
# Setup Ollama for local AI models

set -euo pipefail

# Configuration
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$DOTFILES_DIR/logs"
LOG_FILE="$LOG_DIR/fedora-ollama_$(date +%Y%m%d_%H%M%S).log"

# Flags
SKIP_CONFIRMATION=false

mkdir -p "$LOG_DIR"

# Simple logging
log() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [INFO] $1" | tee -a "$LOG_FILE"
}

error() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [ERROR] $1" | tee -a "$LOG_FILE" >&2
    exit 1
}

success() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') [SUCCESS] $1" | tee -a "$LOG_FILE"
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --yes) SKIP_CONFIRMATION=true; shift ;;
        --help|-h) echo "Usage: $0 [--yes] [--help]"; exit 0 ;;
        *) error "Unknown option: $1" ;;
    esac
done

log "Starting Ollama setup for Fedora"
log "Log file: $LOG_FILE"

# Check if already installed
if command -v ollama &>/dev/null; then
    success "Ollama already installed"
    exit 0
fi

# Install Ollama
log "Installing Ollama..."
if curl -fsSL https://ollama.ai/install.sh | sh; then
    success "Ollama installed successfully"
else
    error "Failed to install Ollama"
fi

# Enable and start service
log "Setting up Ollama service..."
sudo systemctl enable ollama || log "Service enable failed"
sudo systemctl start ollama || log "Service start failed"

# Install basic models
log "Installing basic AI models..."
models=(
    "llama3.2:3b"
    "qwen2.5-coder:3b"
)

for model in "${models[@]}"; do
    log "Installing model: $model"
    ollama pull "$model" || log "Failed to install $model"
done

success "Ollama setup completed!"
log "Use 'ollama list' to see installed models"