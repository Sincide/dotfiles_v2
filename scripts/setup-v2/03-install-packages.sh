#!/usr/bin/env bash

# Phase 3: Package Installation
#
# This script installs all the packages required for the Evil Space dotfiles.

set -euo pipefail

# --- Imports ---
# shellcheck source=./../utils/logging.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../utils/logging.sh"

# --- Package Lists ---
readonly -A PACKAGES=(
    ["essential"]="
        base-devel
        git
        wget
        curl
        unzip
        ripgrep
        fd
        fzf
    "
    ["aur_helper"]="
        yay
    "
    ["wm"]="
        hyprland
        hyprpaper
        hyprpicker
        hyprshot
        xdg-desktop-portal-hyprland
    "
    ["ui"]="
        waybar
        rofi-wayland
        kitty
        dunst
        noto-fonts
        noto-fonts-cjk
        noto-fonts-emoji
        ttf-jetbrains-mono
        ttf-font-awesome
    "
    ["theming"]="
        matugen-bin
        pywal
    "
    ["apps"]="
        thunar
        thunar-archive-plugin
        thunar-volman
        gvfs
        file-roller
        firefox
        vlc
        gimp
        inkscape
        obs-studio
    "
    ["dev"]="
        neovim
        docker
        docker-compose
        nodejs
        npm
        python
        go
    "
)

# --- Functions ---
install_packages() {
    local packages_to_install="$1"
    local package_manager="$2"

    if [[ -z "$packages_to_install" ]]; then
        return
    fi

    log "INFO" "Installing packages with ${package_manager}..."
    # shellcheck disable=SC2086
    if ! ${package_manager} -S --noconfirm --needed ${packages_to_install};
    then
        log "ERROR" "Failed to install packages with ${package_manager}."
        return 1
    fi
}

# --- Main Execution ---
main() {
    log "SECTION" "Phase 3: Package Installation"

    local minimal=false
    if [[ "$*" == *"--minimal"* ]]; then
        minimal=true
    fi

    local packages_to_install=""
    packages_to_install+="${PACKAGES["essential"]}"
    packages_to_install+="${PACKAGES["aur_helper"]}"
    packages_to_install+="${PACKAGES["wm"]}"
    packages_to_install+="${PACKAGES["ui"]}"
    packages_to_install+="${PACKAGES["theming"]}"

    if [[ "$minimal" == "false" ]]; then
        packages_to_install+="${PACKAGES["apps"]}"
        packages_to_install+="${PACKAGES["dev"]}"
    fi

    install_packages "${packages_to_install}" "sudo pacman"

    # Install AUR packages
    local aur_packages_to_install=""
    aur_packages_to_install+="${PACKAGES["aur_helper"]}"

    if [[ -n "${aur_packages_to_install}" ]]; then
        install_packages "${aur_packages_to_install}" "yay"
    fi

    log "SUCCESS" "Package installation completed successfully."
}

main "$@"
