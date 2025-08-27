#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
AUTO_YES=${AUTO_YES:-false}; DRY_RUN=${DRY_RUN:-false}; VERBOSE=${VERBOSE:-false}; MINIMAL=${MINIMAL:-false}
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

# Define curated package sets (lean but matching capabilities)
core_pkgs=(
  wayland wayland-protocols xorg-xwayland qt5-wayland qt6-wayland
  hyprland waybar dunst rofi-wayland grim slurp swappy wl-clipboard polkit-gnome hypridle hyprlock
  pipewire pipewire-alsa pipewire-pulse pipewire-jack wireplumber pavucontrol
  ttf-jetbrains-mono-nerd ttf-firacode-nerd noto-fonts noto-fonts-emoji ttf-liberation ttf-dejavu
  kitty fish tmux ripgrep fd fzf eza bat jq fastfetch htop btop tree unzip p7zip unrar brightnessctl libnotify cliphist
  swww
)

# Development
dev_pkgs=(python python-pytz nodejs npm rust go gcc clang cmake make ninja meson git-lfs github-cli lazygit neovim nano nano-syntax-highlighting zed docker docker-compose)

# Theming (repo packages only; AUR handled below)
theme_pkgs=(imagemagick swww papirus-icon-theme bibata-cursor-theme fontconfig)

# Multimedia (optional)
media_pkgs=(mpv ffmpeg gstreamer gst-plugins-base gst-plugins-good webp-pixbuf-loader yt-dlp vlc)

# Gaming (optional)
game_pkgs=(steam gamemode lib32-gamemode mangohud lib32-mangohud wine winetricks dxvk-bin vkd3d corectrl radeontop vulkan-tools vulkan-radeon lib32-vulkan-radeon mesa-utils ddcutil)

# Optional apps
optional_pkgs=(brave-bin signal-desktop telegram-desktop rclone putty filezilla remmina bitwarden cpu-x gnome-disk-utility)

pac_update || true

install_pkgs "${core_pkgs[@]}"
install_pkgs "${dev_pkgs[@]}"
install_pkgs "${theme_pkgs[@]}"
# AUR theming tools
yay_install matugen-bin || yay_install matugen || true

if ! $MINIMAL; then
  install_pkgs "${media_pkgs[@]}"
  install_pkgs brave-bin
  install_pkgs "${game_pkgs[@]}"
  install_pkgs "${optional_pkgs[@]}"
else
  _log INFO "Minimal mode: skipping multimedia, gaming, optional"
fi

_log SUCCESS "Packages installed"
