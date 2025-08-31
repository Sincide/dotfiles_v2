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
  pipewire pipewire-alsa pipewire-pulse pipewire-jack wireplumber pavucontrol pamixer
  ttf-jetbrains-mono-nerd ttf-firacode-nerd noto-fonts noto-fonts-emoji ttf-liberation ttf-dejavu
  alacritty fish tmux ripgrep fd fzf eza bat jq macchina htop btop tree unzip p7zip unrar brightnessctl libnotify cliphist nmap
  swww python-terminaltexteffects
)

# Development
dev_pkgs=(python python-pytz nodejs npm rust go gcc clang cmake make ninja meson git-lfs github-cli lazygit neovim nano nano-syntax-highlighting zed docker docker-compose)

# Theming (repo packages only; AUR handled below)
theme_pkgs=(imagemagick swww papirus-icon-theme bibata-cursor-theme fontconfig)

# Multimedia (optional)
media_pkgs=(mpv ffmpeg gstreamer gst-plugins-base gst-plugins-good webp-pixbuf-loader yt-dlp vlc)

# Gaming (optional) - Repository packages only
game_pkgs=(steam gamemode lib32-gamemode mangohud lib32-mangohud wine winetricks corectrl radeontop vulkan-tools vulkan-radeon lib32-vulkan-radeon mesa-utils ddcutil)

# Gaming AUR packages (handled separately)
game_aur_pkgs=(dxvk-bin vkd3d)

# Optional apps - Repository packages only
optional_pkgs=(telegram-desktop rclone putty filezilla remmina bitwarden gnome-disk-utility)

# Optional AUR packages
optional_aur_pkgs=(brave-bin signal-desktop cpu-x)

# Snapper + Limine integration AUR packages
snapper_aur_pkgs=(limine-snapper-sync limine-mkinitcpio-hook)

# Update package database with proper error handling
if ! pac_update; then
    _log ERROR "Failed to update package database - this may cause installation failures"
    _log WARN "Continuing anyway, but some packages may not install correctly"
fi

install_pkgs "${core_pkgs[@]}"
install_pkgs "${dev_pkgs[@]}"
install_pkgs "${theme_pkgs[@]}"
# AUR theming tools with fallback
_log STEP "Installing matugen (Material Design 3 theme generator)"
if ! yay_install matugen-bin; then
    _log WARN "matugen-bin failed, trying matugen from source"
    if ! yay_install matugen; then
        _log ERROR "Failed to install matugen - dynamic theming will not work"
        _log WARN "You can install manually later: yay -S matugen-bin"
    fi
fi

if ! $MINIMAL; then
  install_pkgs "${media_pkgs[@]}"
  install_pkgs "${game_pkgs[@]}"
  install_pkgs "${optional_pkgs[@]}"
  
  # Install AUR packages separately
  yay_install "${game_aur_pkgs[@]}"
  yay_install "${optional_aur_pkgs[@]}"
fi

# Install snapper+limine integration (always install for system backup/recovery)
_log STEP "Installing Snapper + Limine bootloader integration"
yay_install "${snapper_aur_pkgs[@]}"

else
  _log INFO "Minimal mode: skipping multimedia, gaming, optional"
fi

# Validate critical package installation
_log STEP "Validating critical package installation"
critical_commands=(hyprland waybar dunst rofi macchina alacritty fish)
missing_commands=()

for cmd in "${critical_commands[@]}"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        missing_commands+=("$cmd")
        _log WARN "Missing critical command: $cmd"
    fi
done

if [[ ${#missing_commands[@]} -eq 0 ]]; then
    _log SUCCESS "All critical packages installed and available"
else
    _log ERROR "Missing ${#missing_commands[@]} critical commands: ${missing_commands[*]}"
    _log ERROR "Desktop environment may not function correctly"
    _log WARN "Try: yay -S ${missing_commands[*]}"
fi

_log SUCCESS "Package installation phase completed"
