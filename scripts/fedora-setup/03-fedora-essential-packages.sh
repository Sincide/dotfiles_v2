#!/bin/bash

# Fedora Essential Packages Installation Script
# Core system packages needed for Hyprland desktop

# Source utilities and initialize
source "$(dirname "${BASH_SOURCE[0]}")/_utils.sh"
setup_error_handling
init_script

show_help() {
    cat << EOF
Fedora Essential Packages Installation Script
This script installs core system packages needed for Hyprland desktop environment.

Usage: $0 [OPTIONS]

Options:
    --dry-run           Show what would be installed without installing
    --yes               Skip confirmation prompts
    --debug             Enable debugging output
    --help, -h          Show this help message
EOF
}

# Essential packages for Hyprland desktop
declare -ra ESSENTIAL_PACKAGES=(
    # Core Hyprland packages
    "hyprland"
    "hyprpaper"
    "hyprlock"
    "hypridle"
    "xdg-desktop-portal-hyprland"
    
    # Wayland essentials
    "wayland-devel"
    "wayland-protocols-devel"
    "wlroots-devel"
    "seatd"
    
    # Terminal and shell
    "kitty"
    "fish"
    
    # File manager and utilities
    "thunar"
    "thunar-archive-plugin"
    "thunar-media-tags-plugin"
    "file-roller"
    
    # Fonts
    "fontconfig"
    "google-noto-fonts-common"
    "google-noto-emoji-fonts"
    "google-noto-sans-fonts"
    "google-noto-serif-fonts"
    "fira-code-fonts"
    "jetbrains-mono-fonts-all"
    
    # Audio system
    "pipewire"
    "pipewire-alsa"
    "pipewire-pulseaudio"
    "pipewire-jack-audio-connection-kit"
    "wireplumber"
    "pavucontrol"
    
    # Network utilities
    "NetworkManager"
    "NetworkManager-wifi"
    "network-manager-applet"
    
    # System utilities
    "git"
    "curl"
    "wget"
    "unzip"
    "zip"
    "tar"
    "htop"
    "fastfetch"
    "tree"
    "which"
    "nano"
    "vim-enhanced"
    
    # Graphics and hardware
    "mesa-dri-drivers"
    "mesa-vulkan-drivers"
    "vulkan-tools"
    
    # Authentication (using hyprland-polkit-agent from COPR instead of polkit-gnome)
    "polkit"
    
    # Clipboard and screenshot
    "wl-clipboard"
    "grim"
    "slurp"
    
    # Notification daemon
    "dunst"
    
    # Application launcher
    "fuzzel"
    
    # Status bar
    "waybar"
    
    # System monitor
    "btop"
)

# Main function
main() {
    parse_common_args "$@"
    
    log_section "Fedora Essential Packages Installation"
    log_info "Installing ${#ESSENTIAL_PACKAGES[@]} essential packages for Hyprland desktop"
    
    # Install essential packages
    if install_packages "Essential" "${ESSENTIAL_PACKAGES[@]}"; then
        log_success "Essential packages installation completed successfully"
    else
        log_error "Some essential packages failed to install"
        exit 1
    fi
    
    log_info "Essential packages installation complete. Check log: $LOG_FILE"
}

# Run main function
main "$@"