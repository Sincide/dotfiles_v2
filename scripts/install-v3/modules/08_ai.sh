#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
AUTO_YES=${AUTO_YES:-false}; DRY_RUN=${DRY_RUN:-false}; VERBOSE=${VERBOSE:-false}
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log SECTION "AI Platform (Ollama)"
if ! command -v ollama >/dev/null 2>&1; then
  _log STEP "Installing Ollama"
  if $DRY_RUN; then _log INFO "[DRY] curl | sh"; else curl -fsSL https://ollama.com/install.sh | sh >>"$MASTER_LOG" 2>&1; fi
fi

# Create/enable user service
run mkdir -p "$HOME/.config/systemd/user"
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
run systemctl --user daemon-reload
run systemctl --user enable --now ollama.service || true

# Optional small default models
if $AUTO_YES; then
  _log STEP "Pulling default small models"
  run ollama pull llama3.2:3b || true
  run ollama pull nomic-embed-text:latest || true
fi

_log SUCCESS "AI platform ready"
