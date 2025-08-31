#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Deploying dotfiles to ~/.config via symlinks"
conf_map=(
  "${DOTFILES_DIR}/config/wm/hypr:${HOME}/.config/hypr"
  "${DOTFILES_DIR}/config/ui/waybar:${HOME}/.config/waybar"
  "${DOTFILES_DIR}/config/terminals/alacritty:${HOME}/.config/alacritty"
  "${DOTFILES_DIR}/config/ui/dunst:${HOME}/.config/dunst"
  "${DOTFILES_DIR}/config/ui/rofi:${HOME}/.config/rofi"
  "${DOTFILES_DIR}/config/ui/swappy:${HOME}/.config/swappy"
  "${DOTFILES_DIR}/config/themes/matugen:${HOME}/.config/matugen"
  "${DOTFILES_DIR}/config/themes/gtk/gtk-3.0:${HOME}/.config/gtk-3.0"
  "${DOTFILES_DIR}/config/themes/gtk/gtk-4.0:${HOME}/.config/gtk-4.0"
  "${DOTFILES_DIR}/config/cli:${HOME}/.config/cli"
  "${DOTFILES_DIR}/config/cli/macchina.toml:${HOME}/.config/macchina/macchina.toml"
  "${DOTFILES_DIR}/config/branding:${HOME}/.config/branding"
  "${DOTFILES_DIR}/config/screensaver/screensaver.toml:${HOME}/.config/alacritty/screensaver.toml"
)

for pair in "${conf_map[@]}"; do
  src="${pair%%:*}"; dst="${pair##*:}"
  [[ -d "$src" || -f "$src" ]] || { _log WARN "Missing source: $src"; continue; }
  run mkdir -p "$(dirname "$dst")"
  symlink_safe "$src" "$dst"
  _log SUCCESS "Linked $(basename "$src")"
done

# Fish config: avoid overwriting user-specific fish_variables
if [[ -d "${DOTFILES_DIR}/config/shell/fish" ]]; then
  run mkdir -p "$HOME/.config/fish"
  for item in config.fish functions; do
    if [[ -e "${DOTFILES_DIR}/config/shell/fish/${item}" ]]; then
      symlink_safe "${DOTFILES_DIR}/config/shell/fish/${item}" "$HOME/.config/fish/${item}"
      _log SUCCESS "Linked fish ${item}"
    fi
  done
fi

# Themes directory (special case)
if [[ -d "${DOTFILES_DIR}/config/themes/assets" ]]; then
  symlink_safe "${DOTFILES_DIR}/config/themes/assets" "$HOME/.themes"
fi

# Bin directory (copy executables instead of symlinking)
if [[ -d "${DOTFILES_DIR}/bin" ]]; then
  run mkdir -p "${HOME}/.local/bin"
  run cp -r "${DOTFILES_DIR}/bin/"* "${HOME}/.local/bin/"
  _log SUCCESS "Copied bin scripts"
fi

_log SUCCESS "Dotfiles deployed"
