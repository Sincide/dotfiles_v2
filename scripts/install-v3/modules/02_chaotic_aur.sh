#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Setting up Chaotic-AUR keyring and mirrorlist"
if [[ -f /etc/pacman.d/chaotic-mirrorlist ]] && grep -q '\[chaotic-aur\]' /etc/pacman.conf; then
  _log SUCCESS "Chaotic-AUR already configured"
  exit 0
fi

ensure_sudo
run sudo pacman-key --recv-key 3056513887B78AEB --keyserver keyserver.ubuntu.com
run sudo pacman-key --lsign-key 3056513887B78AEB
run sudo pacman -U --noconfirm 'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-keyring.pkg.tar.zst'
run sudo pacman -U --noconfirm 'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-mirrorlist.pkg.tar.zst'
if ! grep -q '\[chaotic-aur\]' /etc/pacman.conf; then
  $DRY_RUN || echo -e '\n[chaotic-aur]\nInclude = /etc/pacman.d/chaotic-mirrorlist' | sudo tee -a /etc/pacman.conf >/dev/null
fi
run sudo pacman -Sy
_log SUCCESS "Chaotic-AUR configured"
