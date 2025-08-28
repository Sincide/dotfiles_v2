#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Deploying dotfiles to ~/.config via symlinks"
conf_map=(
  "${DOTFILES_DIR}/config/wm/hypr:${HOME}/.config/hypr"
  "${DOTFILES_DIR}/config/ui/waybar:${HOME}/.config/waybar"
  "${DOTFILES_DIR}/config/editors/kitty:${HOME}/.config/kitty"
  "${DOTFILES_DIR}/config/shell/fish:${HOME}/.config/fish"
  "${DOTFILES_DIR}/config/ui/dunst:${HOME}/.config/dunst"
  "${DOTFILES_DIR}/config/ui/rofi:${HOME}/.config/rofi"
  "${DOTFILES_DIR}/config/ui/swappy:${HOME}/.config/swappy"
  "${DOTFILES_DIR}/config/themes/matugen:${HOME}/.config/matugen"
  "${DOTFILES_DIR}/config/themes/gtk/gtk-3.0:${HOME}/.config/gtk-3.0"
  "${DOTFILES_DIR}/config/themes/gtk/gtk-4.0:${HOME}/.config/gtk-4.0"
  "${DOTFILES_DIR}/config/cli:${HOME}/.config/cli"
  "${DOTFILES_DIR}/config/cli/macchina.toml:${HOME}/.config/macchina/macchina.toml"
)

for pair in "${conf_map[@]}"; do
  src="${pair%%:*}"; dst="${pair##*:}"
  [[ -d "$src" || -f "$src" ]] || { _log WARN "Missing source: $src"; continue; }
  run mkdir -p "$(dirname "$dst")"
  symlink_safe "$src" "$dst"
  _log SUCCESS "Linked $(basename "$src")"
done

# Themes directory (special case)
if [[ -d "${DOTFILES_DIR}/config/themes/assets" ]]; then
  symlink_safe "${DOTFILES_DIR}/config/themes/assets" "$HOME/.themes"
fi

_log SUCCESS "Dotfiles deployed"
