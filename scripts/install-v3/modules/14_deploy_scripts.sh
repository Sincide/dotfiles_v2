#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Deploying helper scripts to ~/.local/bin"
run mkdir -p "$HOME/.local/bin"

# Map of script name -> source path
pairs=(
  "ai-health:${DOTFILES_DIR}/scripts/ai/ai-health.fish"
  "dynamic-theme:${DOTFILES_DIR}/scripts/theming/dynamic_theme_switcher.sh"
  "wallpaper-manager:${DOTFILES_DIR}/scripts/theming/wallpaper_manager.sh"
)

for entry in "${pairs[@]}"; do
  name="${entry%%:*}"; src="${entry##*:}"; dst="$HOME/.local/bin/$name"
  [[ -f "$src" ]] || { _log WARN "Missing $src"; continue; }
  symlink_safe "$src" "$dst"
  run chmod +x "$dst" || true
  _log SUCCESS "Installed $name"
done

_log SUCCESS "Helper scripts deployed"
