#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
AUTO_YES=${AUTO_YES:-false}; DRY_RUN=${DRY_RUN:-false}; VERBOSE=${VERBOSE:-false}
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Installing base build tools and network services"
pac_update || true
install_pkgs base-devel git curl wget networkmanager bluez bluez-utils openssh rsync || true

_log STEP "Ensuring yay is installed"
if ! command -v yay >/dev/null 2>&1; then
  if $DRY_RUN; then
    _log INFO "[DRY] bootstrap yay-bin from AUR"
  else
    ensure_sudo
    run sudo pacman -S --needed --noconfirm base-devel git || true
    tmp=$(mktemp -d)
    pushd "$tmp" >/dev/null
    run git clone https://aur.archlinux.org/yay-bin.git
    pushd yay-bin >/dev/null
    run makepkg -si --noconfirm
    popd >/dev/null; popd >/dev/null
    run rm -rf "$tmp"
  fi
else
  _log SUCCESS "yay already installed"
fi

_log STEP "Enable essential services"
if ! $DRY_RUN; then
  sudo systemctl enable --now NetworkManager || true
  sudo systemctl enable --now bluetooth || true
  sudo systemctl enable --now sshd || true
fi

_log SUCCESS "Prerequisites ready"
