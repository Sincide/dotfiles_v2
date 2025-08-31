#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Setting up user directories and shell"
run mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications" "$HOME/.local/share/fonts" "$HOME/Projects" "$HOME/Scripts" "$HOME/Downloads/Software"

# PATH to local bin for fish/bash
[[ -f "$HOME/.config/fish/config.fish" ]] && grep -q ".local/bin" "$HOME/.config/fish/config.fish" || echo 'set -gx PATH $HOME/.local/bin $PATH' >> "$HOME/.config/fish/config.fish" || true
[[ -f "$HOME/.bashrc" ]] && grep -q ".local/bin" "$HOME/.bashrc" || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc" || true

_log SUCCESS "User environment configured"
