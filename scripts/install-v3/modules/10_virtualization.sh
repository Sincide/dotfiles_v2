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

# Build package list, avoid netcat conflict
virt_pkgs=(qemu-full libvirt virt-manager virt-viewer dnsmasq bridge-utils vde2)
if pacman -Q gnu-netcat >/dev/null 2>&1; then
  _log INFO "gnu-netcat present; skipping openbsd-netcat to avoid conflict"
else
  virt_pkgs+=(openbsd-netcat)
fi

install_pkgs "${virt_pkgs[@]}" || true

# Verify core packages installed before continuing
if ! pacman -Q libvirt >/dev/null 2>&1; then
  _log ERROR "libvirt failed to install; cannot configure services or networks"
  _log INFO "Resolve package conflicts (netcat) and re-run this module"
  exit 1
fi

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
