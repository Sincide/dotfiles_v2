{ config, pkgs, lib, ... }:
{
  # Core desktop package set (no DM; TTY manual start of Hyprland or Niri)
  environment.systemPackages = with pkgs; [
    hyprland
    niri
    waybar
    dunst
    rofi-wayland
    grim slurp swappy wl-clipboard
    swww matugen
    kitty fish tmux
    ripgrep fd fzf eza bat jq fastfetch htop btop
    unzip p7zip unrar
    brightnessctl libnotify cliphist
    neovim git gh lazygit
    python3 nodejs npm rustc cargo go gcc clang cmake ninja meson
  ];

  # No display manager: user will start WM manually from TTY
  services.xserver.enable = false;
}


