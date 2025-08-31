#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
AUTO_YES=${AUTO_YES:-false}; DRY_RUN=${DRY_RUN:-false}
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log SECTION "Claude Code CLI"

# Check if Claude Code is installed and get version
check_claude_update() {
    if ! command -v claude >/dev/null 2>&1; then
        _log INFO "Claude Code not installed"
        return 1
    fi
    
    local current_version
    current_version=$(claude --version 2>/dev/null | grep -o '[0-9]\+\.[0-9]\+\.[0-9]\+' | head -1)
    
    if [[ -z "$current_version" ]]; then
        _log WARN "Could not determine Claude Code version"
        return 1
    fi
    
    _log INFO "Current Claude Code version: $current_version"
    
    # Get latest version from npm
    local latest_version
    latest_version=$(npm view @anthropic-ai/claude-code version 2>/dev/null)
    
    if [[ -z "$latest_version" ]]; then
        _log WARN "Could not check latest version from npm"
        return 0  # Assume current is fine if we can't check
    fi
    
    _log INFO "Latest Claude Code version: $latest_version"
    
    if [[ "$current_version" == "$latest_version" ]]; then
        _log SUCCESS "Claude Code is up to date ($current_version)"
        return 0
    else
        _log INFO "Claude Code update available: $current_version -> $latest_version"
        return 1
    fi
}

# Check version and update if needed
if check_claude_update; then
    exit 0  # Already up to date
fi

# Install or update Claude Code
if $DRY_RUN; then 
    _log INFO "[DRY] npm install -g @anthropic-ai/claude-code --prefix $HOME/.npm-global"
    exit 0
fi

_log STEP "Installing/updating Claude Code..."
run npm install -g @anthropic-ai/claude-code --prefix "$HOME/.npm-global" || run npm install -g @anthropic-ai/claude-code || true

# Verify installation
if command -v claude >/dev/null 2>&1; then
    local final_version
    final_version=$(claude --version 2>/dev/null | grep -o '[0-9]\+\.[0-9]\+\.[0-9]\+' | head -1)
    _log SUCCESS "Claude Code installed: $final_version"
else
    _log WARN "Claude Code may require manual PATH adjustments"
fi
