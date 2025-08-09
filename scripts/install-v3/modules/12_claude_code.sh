#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
AUTO_YES=${AUTO_YES:-false}; DRY_RUN=${DRY_RUN:-false}
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log SECTION "Claude Code CLI"
if command -v claude >/dev/null 2>&1; then _log SUCCESS "Claude Code already installed"; exit 0; fi

# Prefer npm global in user prefix
if $DRY_RUN; then _log INFO "[DRY] npm install -g @anthropic-ai/claude-code"; exit 0; fi
run npm install -g @anthropic-ai/claude-code --prefix "$HOME/.npm-global" || run npm install -g @anthropic-ai/claude-code || true

# Symlink to local bin if needed
if command -v claude >/dev/null 2>&1; then _log SUCCESS "Claude Code installed"; else _log WARN "Claude Code may require manual PATH adjustments"; fi
