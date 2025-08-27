#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Enabling essential user/system services"
ensure_sudo

# System services
run sudo systemctl enable --now NetworkManager || true

# Docker service (if installed)
if command -v docker >/dev/null 2>&1; then
    _log STEP "Enabling Docker service"
    run sudo systemctl enable --now docker || true
    _log SUCCESS "Docker service enabled"
else
    _log INFO "Docker not installed, skipping service enablement"
fi

# User services
run systemctl --user enable --now pipewire-pulse || true
run systemctl --user enable --now wireplumber || true

_log SUCCESS "Services configured"
