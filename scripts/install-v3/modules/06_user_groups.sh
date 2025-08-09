#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Configuring user groups"
ensure_sudo
add_if_exists(){ local g="$1"; getent group "$g" >/dev/null 2>&1 || return 0; groups "$USER" | grep -q "\b$g\b" || run sudo usermod -aG "$g" "$USER"; }
for g in wheel audio video input storage optical render kvm libvirt docker rtkit systemd-journal; do add_if_exists "$g"; done
_log WARN "Logout/login required if any groups added"
_log SUCCESS "User groups configured"
