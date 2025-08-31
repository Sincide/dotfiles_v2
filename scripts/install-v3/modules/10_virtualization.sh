#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log SECTION "Virtualization"
ensure_sudo

# Replace iptables with nft variant if needed
if pacman -Q iptables &>/dev/null && ! pacman -Q iptables-nft &>/dev/null; then
  _log STEP "Switching to iptables-nft"
  run sudo pacman -Rdd --noconfirm iptables
  run sudo pacman -S --noconfirm iptables-nft
fi

install_pkgs qemu-full libvirt virt-manager virt-viewer dnsmasq vde2 bridge-utils openbsd-netcat || true

# Groups
run sudo usermod -aG libvirt "$USER" || true
run sudo usermod -aG kvm "$USER" || true

# Services
run sudo systemctl enable --now libvirtd || true
run sudo systemctl enable --now virtlogd || true

# Resolve virsh path (avoid sudo secure_path issues). If still unavailable, skip network creation.
VIRSH_BIN="$(command -v virsh || true)"
if [[ -z "${VIRSH_BIN}" && -x /usr/bin/virsh ]]; then VIRSH_BIN=/usr/bin/virsh; fi
if [[ -z "${VIRSH_BIN}" ]]; then
  if pacman -Q libvirt >/dev/null 2>&1; then
    _log WARN "libvirt installed but virsh not in PATH; skipping default network creation"
  else
    _log WARN "libvirt not installed successfully; skipping default network creation"
  fi
  _log INFO "You can re-run this module after relogin or run: sudo virsh net-define/start/autostart default"
  _log SUCCESS "Virtualization base setup complete (services/groups configured)"
  exit 0
fi

# Default network
if ! "$VIRSH_BIN" net-list --all 2>/dev/null | grep -q default; then
  _log STEP "Creating default libvirt network"
  tmp=$(mktemp)
  cat > "$tmp" <<'XML'
<network>
  <name>default</name>
  <forward mode='nat'/>
  <bridge name='virbr0' stp='on' delay='0'/>
  <ip address='192.168.122.1' netmask='255.255.255.0'>
    <dhcp>
      <range start='192.168.122.2' end='192.168.122.254'/>
    </dhcp>
  </ip>
</network>
XML
  run sudo "$VIRSH_BIN" net-define "$tmp"
  run sudo "$VIRSH_BIN" net-start default
  run sudo "$VIRSH_BIN" net-autostart default
  run rm -f "$tmp"
fi

_log SUCCESS "Virtualization configured (logout/login may be required)"
