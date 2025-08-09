#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
AUTO_YES=${AUTO_YES:-false}; DRY_RUN=${DRY_RUN:-false}; VERBOSE=${VERBOSE:-false}
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Installing base build tools and network services"
pac_update || true
install_pkgs base-devel git curl wget networkmanager bluez bluez-utils openssh rsync || true

_log STEP "Enable essential services"
if ! $DRY_RUN; then
  sudo systemctl enable --now NetworkManager || true
  sudo systemctl enable --now bluetooth || true
  sudo systemctl enable --now sshd || true
fi

_log SUCCESS "Prerequisites ready"
