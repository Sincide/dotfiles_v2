#!/usr/bin/env bash
set -euo pipefail

# Evil Space NixOS bootstrap (Nix-only assets live under nix/)
# Flow:
# 1) Install NixOS 25.05 (graphical installer), select "No desktop"
# 2) Reboot, login, then:
#    git clone <repo> ~/dotfiles && cd ~/dotfiles
#    bash nix/bootstrap.sh

USER_NAME="${USER_NAME:-$USER}"
HOST_PROFILE="${HOST_PROFILE:-main}"
NIX_DIR="$HOME/dotfiles/nix"
ETC_NIXOS="/etc/nixos"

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

echo "-- Switch system using repo flake"
sudo nixos-rebuild switch --flake "$NIX_DIR#${HOST_PROFILE}"

echo "== Bootstrap complete =="
echo "Manual next step: log in on TTY and run 'Hyprland' or 'niri' to start the session."


