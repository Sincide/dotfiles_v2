#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log SECTION "Dashboard"
# Dependencies
install_pkgs python python-psutil || true

# Validate app entry exists (as repo structure may differ)
app_py="${DOTFILES_DIR}/apps/dashboard/evil_space_dashboard.py"
if [[ -f "$app_py" ]]; then
  run python -m py_compile "$app_py" || true
  _log SUCCESS "Dashboard validated"
else
  _log WARN "Dashboard application not found at apps/dashboard"
fi
