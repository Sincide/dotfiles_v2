#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
AUTO_YES=${AUTO_YES:-false}; DRY_RUN=${DRY_RUN:-false}
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log SECTION "Storage mounting helpers"
ensure_sudo

# Create common mount points
for mp in /mnt/Media /mnt/Stuff /mnt/Storage /mnt/Backup; do run sudo mkdir -p "$mp"; done

# Do not auto-write fstab entries here; provide helper function
cat > "$HOME/.local/bin/storage" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
cmd="${1:-help}"; shift || true
case "$cmd" in
  list) lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT ;;
  usage) df -h --total | tail -n1 ;;
  mounts) mount | grep -E "/mnt|/media" || true ;;
  remount) sudo mount -a ;;
  help|*) echo "storage {list|usage|mounts|remount}" ;;
 esac
EOF
run chmod +x "$HOME/.local/bin/storage"

_log SUCCESS "Storage helpers ready"
