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

# Default network
if ! sudo virsh net-list --all | grep -q default; then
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
  run sudo virsh net-define "$tmp"
  run sudo virsh net-start default
  run sudo virsh net-autostart default
  run rm -f "$tmp"
fi

_log SUCCESS "Virtualization configured (logout/login may be required)"
