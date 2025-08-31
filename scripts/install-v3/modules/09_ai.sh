#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
AUTO_YES=${AUTO_YES:-false}; DRY_RUN=${DRY_RUN:-false}; VERBOSE=${VERBOSE:-false}
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log SECTION "AI Platform (Ollama)"

# Install Ollama if missing
if ! command -v ollama >/dev/null 2>&1; then
  _log STEP "Installing Ollama"
  if $DRY_RUN; then
    _log INFO "[DRY] curl -fsSL https://ollama.com/install.sh | sh"
  else
    run bash -lc "curl -fsSL https://ollama.com/install.sh | sh"
  fi
fi

# Validate installation
if ! command -v ollama >/dev/null 2>&1; then
  _log ERROR "Ollama binary not found after install"
  exit 1
fi

# Create/enable user service
run mkdir -p "$HOME/.config/systemd/user"
if ! $DRY_RUN; then
  cat > "$HOME/.config/systemd/user/ollama.service" <<EOF
[Unit]
Description=Ollama
After=network-online.target
[Service]
Type=exec
ExecStart=$(command -v ollama || echo /usr/bin/ollama) serve
Restart=always
RestartSec=3
[Install]
WantedBy=default.target
EOF
fi
run systemctl --user daemon-reload
run systemctl --user enable --now ollama.service || true

# Wait for service (best-effort)
if ! $DRY_RUN; then
  _log STEP "Waiting for Ollama service"
  for _ in {1..60}; do
    if ollama --version >/dev/null 2>&1; then
      curl -fsS "http://127.0.0.1:11434/api/tags" >/dev/null 2>&1 && break
    fi
    sleep 1
  done
fi

# Optional small default models
if $AUTO_YES; then
  _log STEP "Pulling default small models"
  run ollama pull llama3.2:3b || true
  run ollama pull nomic-embed-text:latest || true
fi

_log SUCCESS "AI platform ready"
