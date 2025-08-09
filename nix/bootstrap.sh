#!/usr/bin/env bash
set -euo pipefail

# Evil Space NixOS bootstrap (Nix-only assets live under nix/)
# Flow:
# 1) Install NixOS 25.05 (graphical installer), select "No desktop"
# 2) Reboot, login, then:
#    git clone <repo> ~/dotfiles && cd ~/dotfiles
#    bash nix/bootstrap.sh

USER_NAME="${USER_NAME:-$USER}"
# Auto-select host profile when not provided, prefer GRUB/BIOS in VMs
if [[ -z "${HOST_PROFILE:-}" ]]; then
  if [[ -d /sys/firmware/efi ]]; then
    HOST_PROFILE="main"
  else
    HOST_PROFILE="vm"
  fi
else
  # If main selected but system lacks EFI, fallback to vm to avoid systemd-boot failure
  if [[ "$HOST_PROFILE" == "main" && ! -d /sys/firmware/efi ]]; then
    echo "WARN: No EFI detected but 'main' profile selected; switching to 'vm' to use GRUB."
    HOST_PROFILE="vm"
  fi
fi
NIX_DIR="$HOME/dotfiles/nix"
ETC_NIXOS="/etc/nixos"
DOTFILES_DIR="$HOME/dotfiles"

echo "== Evil Space NixOS bootstrap =="
echo "User: $USER_NAME | Host profile: $HOST_PROFILE"

if [[ ! -d "$NIX_DIR" ]]; then
  echo "Error: $NIX_DIR not found. Clone repo to ~/dotfiles first." >&2
  exit 1
fi

if [[ $EUID -ne 0 ]]; then
  echo "Requesting sudo..."; sudo -v
fi

echo "-- Ensure /etc/nixos exists"
sudo mkdir -p "$ETC_NIXOS"

TARGET_HW="$NIX_DIR/hosts/$HOST_PROFILE/hardware-configuration.nix"
echo "-- Ensure hardware-configuration.nix exists in repo host dir: $TARGET_HW"
mkdir -p "$NIX_DIR/hosts/$HOST_PROFILE"
if [[ -f "$ETC_NIXOS/hardware-configuration.nix" ]]; then
  sudo cp -f "$ETC_NIXOS/hardware-configuration.nix" "$TARGET_HW" || true
fi

# If still missing or malformed, (re)generate using nixos-generate-config
if [[ ! -f "$TARGET_HW" ]] || ! grep -q 'fileSystems\..*"/"' "$TARGET_HW" 2>/dev/null; then
  echo "-- Generating hardware-configuration via nixos-generate-config"
  tmpdir=$(mktemp -d)
  sudo nixos-generate-config --root / --dir "$tmpdir"
  if [[ -f "$tmpdir/hardware-configuration.nix" ]]; then
    sudo cp -f "$tmpdir/hardware-configuration.nix" "$TARGET_HW"
  else
    echo "ERROR: nixos-generate-config did not produce hardware-configuration.nix" >&2
    exit 1
  fi
  rm -rf "$tmpdir"
fi

echo "-- Using hardware-configuration at: $TARGET_HW"
sed -n '1,80p' "$TARGET_HW" | sed 's/^/   | /' || true

# Ensure the hardware file is part of the flake source (must be tracked by git)
REL_PATH="nix/hosts/$HOST_PROFILE/hardware-configuration.nix"
if command -v git >/dev/null 2>&1 && git -C "$DOTFILES_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "-- Adding $REL_PATH to git so flake can include it"
  git -C "$DOTFILES_DIR" add -f "$REL_PATH" || true
  if [[ "${AUTO_COMMIT_HARDWARE:-1}" == "1" ]]; then
    git -C "$DOTFILES_DIR" commit -m "nixos($HOST_PROFILE): add hardware-configuration.nix (bootstrap)" --no-verify >/dev/null 2>&1 || true
  fi
else
  echo "WARN: Not a git repo; flake may not include $REL_PATH if the source filter excludes it"
fi

echo "-- Switch system using repo flake"
sudo nixos-rebuild switch --flake "$NIX_DIR#${HOST_PROFILE}"

echo "== Bootstrap complete =="
echo "Manual next step: log in on TTY and run 'Hyprland' or 'niri' to start the session."


