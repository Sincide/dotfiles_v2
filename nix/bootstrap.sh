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

echo "-- Copy hardware-configuration.nix into repo host dir if present"
if [[ -f "$ETC_NIXOS/hardware-configuration.nix" ]]; then
  sudo cp -f "$ETC_NIXOS/hardware-configuration.nix" "$NIX_DIR/hosts/$HOST_PROFILE/" || true
fi

echo "-- Switch system using repo flake"
sudo nixos-rebuild switch --flake "$NIX_DIR#${HOST_PROFILE}"

echo "== Bootstrap complete =="
echo "Manual next step: log in on TTY and run 'Hyprland' or 'niri' to start the session."


