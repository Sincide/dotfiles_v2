#!/bin/bash

# Comprehensive Package Installation Script for Fedora
# Author: Martin's Dotfiles - Modular Version
# Description: Install all package categories using dnf with full output visibility

set -euo pipefail

# Configuration
readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/packages-fedora_$(date +%Y%m%d_%H%M%S).log"

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[0;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m' # No Color

# Flags
INSTALL_ESSENTIAL=true
INSTALL_DEVELOPMENT=true
INSTALL_THEMING=true
INSTALL_MULTIMEDIA=true
INSTALL_GAMING=true
INSTALL_OPTIONAL=true
DRY_RUN=false
SKIP_CONFIRMATION=false

# Add --only-gaming flag
ONLY_GAMING=false

# Initialize logging
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting package installation for Fedora - $(date)" >> "$LOG_FILE"
    echo "[LOG] Script: $SCRIPT_NAME" >> "$LOG_FILE"
}

# Logging functions
log_info() {
    local msg="[INFO] $1"
    echo -e "${BLUE}$msg${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"
}

log_success() {
    local msg="[SUCCESS] $1"
    echo -e "${GREEN}✓ $msg${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"
}

log_error() {
    local msg="[ERROR] $1"
    echo -e "${RED}✗ $msg${NC}" >&2
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"
}

log_warning() {
    local msg="[WARNING] $1"
    echo -e "${YELLOW}⚠ $msg${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "$LOG_FILE"
}

log_section() {
    local msg="$1"
    echo -e "${CYAN}=== $msg ===${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') [SECTION] $msg" >> "$LOG_FILE"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if dnf is installed
    if ! command -v dnf &>/dev/null; then
        log_error "dnf is not installed. This script is for Fedora."
        exit 1
    fi
    log_success "dnf is available"
    
    # Check if running on Fedora
    if [[ ! -f /etc/fedora-release ]]; then
        log_error "Not running on Fedora"
        exit 1
    fi
    
    # Check sudo access
    if ! sudo -v &>/dev/null; then
        log_error "No sudo access"
        exit 1
    fi
    
    log_success "Prerequisites check passed"

    log_info "Enabling solopasha/hyprland COPR repository..."
    if ! sudo dnf copr enable -y solopasha/hyprland; then
        log_error "Failed to enable solopasha/hyprland COPR repository"
        exit 1
    fi
    log_success "solopasha/hyprland COPR repository enabled"
}

# Install packages from array with full output
install_packages() {
    local category="$1"
    shift
    local packages=("$@")
    
    if [[ ${#packages[@]} -eq 0 ]]; then
        log_warning "No packages to install for $category"
        return 0
    fi
    
    log_section "Installing $category Packages (${#packages[@]} packages)"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would install:"
        for pkg in "${packages[@]}"; do
            echo "  • $pkg"
        done
        return 0
    fi
    
    local failed_packages=()
    local installed_count=0
    
    # Separate packages by those needing a COPR repo
    local dnf_packages=()
    local copr_packages=()
    for package in "${packages[@]}"; do
        if [[ "$package" == *"@copr:"* ]]; then
            copr_packages+=("$package")
        else
            dnf_packages+=("$package")
        fi
    done

    # Install packages from standard repos
    if [[ ${#dnf_packages[@]} -gt 0 ]]; then
        log_info "Installing from official repositories..."
        if sudo dnf install -y "${dnf_packages[@]}"; then
            log_success "DNF packages installed successfully"
            installed_count=$((installed_count + ${#dnf_packages[@]}))
        else
            log_error "Failed to install some DNF packages"
            # Find out which packages failed
            for pkg in "${dnf_packages[@]}"; do
                if ! dnf -q list installed "$pkg" >/dev/null 2>&1; then
                    failed_packages+=("$pkg")
                fi
            done
        fi
    fi

    # Install packages from COPR repos
    if [[ ${#copr_packages[@]} -gt 0 ]]; then
        log_info "Installing from COPR repositories..."
        for package_with_repo in "${copr_packages[@]}"; do
            repo=$(echo "$package_with_repo" | cut -d'@' -f2)
            package=$(echo "$package_with_repo" | cut -d'@' -f1)
            log_info "Enabling COPR repository: $repo"
            if sudo dnf copr enable -y "$repo"; then
                log_info "Installing $package from $repo"
                if sudo dnf install -y "$package"; then
                    log_success "$package installed successfully"
                    installed_count=$((installed_count + 1))
                else
                    log_error "Failed to install $package from $repo"
                    failed_packages+=("$package")
                fi
            else
                log_error "Failed to enable COPR repository: $repo"
                failed_packages+=("$package")
            fi
        done
    fi
    
    echo
    log_success "$category: $installed_count/${#packages[@]} packages processed"
    
    if [[ ${#failed_packages[@]} -gt 0 ]]; then
        log_warning "Failed packages in $category:"
        for pkg in "${failed_packages[@]}"; do
            echo "  ✗ $pkg"
        done
    fi
}

# Package lists - EDIT THESE TO CUSTOMIZE YOUR INSTALLATION
# Comment out packages you don't want by adding # at the beginning of the line

# Essential System Packages
get_essential_packages() {
    local packages=(
        # Base system
        "@Development Tools"
        "git"
        "curl"
        "wget"
        "unzip"
        "tree"
        "htop"
        "btop"
        "fastfetch"
        "gum"
        "bc"
        
        # Network and system utilities
        "NetworkManager"
        "network-manager-applet"
        "bluez"
        "bluez-utils"
        "openssh"
        "rsync"
        
        # Audio
        "pipewire"
        "pipewire-alsa"
        "pipewire-pulseaudio"
        "pipewire-jack-audio-connection-kit"
        "wireplumber"
        "pavucontrol"
        "pulseaudio-utils"
        
        # Display and wayland
        "wayland"
        "wayland-protocols-devel"
        "xorg-x11-server-Xwayland"
        "xorg-x11-xlsclients"
        "qt5-qtwayland"
        "qt6-qtwayland"
        
        # Hyprland and core WM components
        "hyprland"
        "waybar-git"
        "dunst"
        "fuzzel"
        "grim"
        "slurp"
        "swappy"
        "wl-clipboard"
        "polkit-gnome"
        
        # Fonts
        "nerd-fonts@copr:che/nerd-fonts"
        "google-noto-sans-fonts"
        "google-noto-emoji-fonts"
        "liberation-mono-fonts"
        "dejavu-sans-mono-fonts"
        
        # File management
        "ranger"
        "nemo"
        "nemo-fileroller"
        "cinnamon-desktop"
        "tumbler"
        "file-roller"
        
        # Text editors
        "nano"
        "vim-enhanced"
        "micro@copr:scop/micro"
        
        # System monitoring
        "lm_sensors"
        "acpi"
        "upower"
        
        # Audio and media control
        "pamixer@copr:aleasto/pamixer"
        "playerctl"
        
        # Brightness control
        "brightnessctl"
        
        # Clipboard management
        "cliphist"
        
        # Notifications
        "libnotify"
        
        # Archive support
        "p7zip"
        "unrar"
    )
    printf '%s\n' "${packages[@]}"
}

# Development Packages
get_development_packages() {
    local packages=(
        # Programming languages
        "python3"
        "python3-pytz"
        "nodejs"
        "npm"
        "rust"
        "golang"
        "lua"
        
        # Build tools and compilers
        "gcc"
        "clang"
        "cmake"
        "make"
        "ninja-build"
        "meson"
        
        # Version control
        "git-lfs"
        "gh"
        "lazygit@copr:atim/lazygit"
        
        # Text editors and IDEs
        "neovim"
        # "code"  # Uncomment if you want VS Code
        "cursor@copr:unixlover/cursor"
        
        # Development tools
        "ripgrep"
        "fd-find"
        "fzf"
        "eza@copr:dturner/eza"
        "bat"
        "zoxide@copr:atim/zoxide"
        "jq"
        
        # AI and Machine Learning
        "ollama@copr:mwprado/ollama"
        
        # Container tools
        "docker-ce"
        "docker-compose"
        "podman"
        
        # Network tools
        "wireshark-qt"
        "nmap"
        "tcpdump"
        
        # Terminal tools
        "kitty"
        "fish"
        "tmux"
        "zellij@copr:varlad/zellij"
        
        # Documentation
        "man-db"
        "man-pages"
        "tldr"
        
        # Performance profiling
        "perf"
    )
    printf '%s\n' "${packages[@]}"
}

# Theming Packages
get_theming_packages() {
    local packages=(
        # Color and theming tools
        "matugen"
        "ImageMagick"
        "feh"
        
        # Icon themes
        "papirus-icon-theme"
        
        # GTK themes
        "arc-theme"
        "materia-gtk-theme"
        "adw-gtk3-theme"
        
        # Cursor themes
        "bibata-cursor-themes"
        "capitaine-cursors"
        
        # Wallpaper tools
        "swww"
        
        # Font management
        "fontconfig"
        "font-manager"
        
        # Additional fonts
        "fira-code-fonts"
        "fontawesome-fonts"
        "material-design-icons-fonts"
        "roboto-fonts"
        "ubuntu-family-fonts"
        "inter-font"
        "cascadia-code-fonts"
        
        # Terminal theming
        "lolcat"
        "figlet"
        "cowsay"
        
        # Screenshot and recording
        "peek"
        
        # Theme tools
        "qt5ct"
        "qt6ct"
        "nwg-look"
        
        # Additional theming utilities
        # "pokemon-colorscripts-git" # Not available in COPR
        "cava"
        # "pipes.sh" # Not available in COPR
    )
    printf '%s\n' "${packages[@]}"
}

# Multimedia Packages
get_multimedia_packages() {
    local packages=(
        # Essential media tools
        "mpv"
        "feh"
        "ffmpeg"
        "gstreamer1"
        "gstreamer1-plugins-base"
        "gstreamer1-plugins-good"
        "webp-pixbuf-loader"
        "yt-dlp"
        
        # Media organization and metadata
        "filebot@https://raw.githubusercontent.com/filebot/plugins/master/yum/main.repo"
        "libmediainfo"
        "libzen"
        "mediainfo"
        
        # Additional media players
        "vlc"
        "celluloid"
        #"spotify"
        
        # Creative tools
        #"simplescreenrecorder"
        
        # Uncomment packages you want:
        # "libreoffice"
        # "gimp"
        # "inkscape"
        # "krita"
        # "kdenlive"
        # "blender"
        # "audacity"
    )
    printf '%s\n' "${packages[@]}"
}

# Gaming Packages
get_gaming_packages() {
    local packages=(
        # Essential gaming
        "steam"
        "gamemode"
        "mangohud"
        "wine"
        "winetricks"
        
        # Gaming tools
        "wine-dxvk"
        "vkd3d"
        "goverlay"
        "corectrl@copr:gloriouseggroll/corectrl"
        "discord"
        
        # Performance monitoring
        "radeontop"
        
        # Graphics diagnostics
        "mesa-utils"      # Provides glxinfo
        "vulkan-tools"    # Provides vulkaninfo
        
        # Monitor control
        "ddcutil"         # For external monitor brightness control
        
        # Uncomment packages you want:
        # "lutris"
        "heroic-games-launcher-bin@copr:atim/heroic-games-launcher"
        # "bottles"
        # "retroarch"
        # "nvtop"
    )
    printf '%s\n' "${packages[@]}"
}

# Optional Packages
get_optional_packages() {
    local packages=(
        # Communication
        "signal-desktop"
        "telegram-desktop"
        
        # Browsers
        "brave-browser@https://brave-browser-rpm-release.s3.brave.com/brave-browser.repo"
        
        # Cloud storage
        "rclone"
        
        # Virtualization
        "qemu"
        "virt-manager"
        
        # Network utilities
        "putty"
        "filezilla"
        "remmina"
        
        # Password managers
        "bitwarden"
        
        # Social media
        "whatsapp-for-linux@copr:some-user/whatsapp-for-linux" # Placeholder, needs a real COPR repo
        
        # System information
        "cpu-x"
        
        # Backup tools
        "rsync"
        
        # Partition tools
        "gnome-disk-utility"
        
        
        # Uncomment packages you want:
        # "firefox"
        # "chromium"
        # "VirtualBox"
        # "obsidian"
        # "keepassxc"
        # "timeshift"
        # "gparted"
    )
    printf '%s\n' "${packages[@]}"
}

# Show usage
show_usage() {
    cat << EOF
Usage: $SCRIPT_NAME [OPTIONS]

Comprehensive package installation script for all categories on Fedora.

OPTIONS:
    -h, --help              Show this help message
    -n, --dry-run           Show what would be installed without installing
    -y, --yes               Skip confirmation prompts
    --no-essential          Skip essential packages
    --no-development        Skip development packages
    --no-theming            Skip theming packages
    --no-multimedia         Skip multimedia packages
    --no-gaming             Skip gaming packages
    --no-optional           Skip optional packages
    --only-gaming           Only install gaming packages

DESCRIPTION:
    This script installs packages from all categories using dnf.
    Edit the package arrays in the script to customize which packages are installed.

CATEGORIES:
    • Essential:    Core system packages (Hyprland, audio, fonts, etc.)
    • Development:  Programming tools, languages, IDEs
    • Theming:      GTK themes, icons, cursors, fonts
    • Multimedia:   Media players, codecs, creative tools
    • Gaming:       Steam, wine, gaming utilities
    • Optional:     Browsers, communication, utilities

EXAMPLES:
    $SCRIPT_NAME                           # Install all categories
    $SCRIPT_NAME --no-gaming --no-optional # Skip gaming and optional
    $SCRIPT_NAME -n                        # Dry run to see packages
    $SCRIPT_NAME -y                        # Install without confirmations

CUSTOMIZATION:
    Edit the get_*_packages() functions in this script to customize which
    packages are installed. Comment out lines with # to skip packages.

EOF
}

# Parse command line arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_usage
                exit 0
                ;;
            -n|--dry-run)
                DRY_RUN=true
                shift
                ;;
            -y|--yes)
                SKIP_CONFIRMATION=true
                shift
                ;;
            --no-essential)
                INSTALL_ESSENTIAL=false
                shift
                ;;
            --no-development)
                INSTALL_DEVELOPMENT=false
                shift
                ;;
            --no-theming)
                INSTALL_THEMING=false
                shift
                ;;
            --no-multimedia)
                INSTALL_MULTIMEDIA=false
                shift
                ;;
            --no-gaming)
                INSTALL_GAMING=false
                shift
                ;;
            --no-optional)
                INSTALL_OPTIONAL=false
                shift
                ;;
            --only-gaming)
                INSTALL_ESSENTIAL=false
                INSTALL_DEVELOPMENT=false
                INSTALL_THEMING=false
                INSTALL_MULTIMEDIA=false
                INSTALL_OPTIONAL=false
                INSTALL_GAMING=true
                ONLY_GAMING=true
                shift
                ;;
            *)
                log_error "Unknown option: $1"
                show_usage
                exit 1
                ;;
        esac
    done
}

# Show installation summary
show_summary() {
    log_section "Installation Summary"
    
    local categories=()
    [[ "$INSTALL_ESSENTIAL" == "true" ]] && categories+=("Essential")
    [[ "$INSTALL_DEVELOPMENT" == "true" ]] && categories+=("Development")
    [[ "$INSTALL_THEMING" == "true" ]] && categories+=("Theming")
    [[ "$INSTALL_MULTIMEDIA" == "true" ]] && categories+=("Multimedia")
    [[ "$INSTALL_GAMING" == "true" ]] && categories+=("Gaming")
    [[ "$INSTALL_OPTIONAL" == "true" ]] && categories+=("Optional")
    
    if [[ ${#categories[@]} -eq 0 ]]; then
        log_warning "No categories selected for installation"
        return 0
    fi
    
    log_info "Selected categories: ${categories[*]}"
    
    # Count total packages
    local total_packages=0
    [[ "$INSTALL_ESSENTIAL" == "true" ]] && total_packages=$((total_packages + $(get_essential_packages | wc -l)))
    [[ "$INSTALL_DEVELOPMENT" == "true" ]] && total_packages=$((total_packages + $(get_development_packages | wc -l)))
    [[ "$INSTALL_THEMING" == "true" ]] && total_packages=$((total_packages + $(get_theming_packages | wc -l)))
    [[ "$INSTALL_MULTIMEDIA" == "true" ]] && total_packages=$((total_packages + $(get_multimedia_packages | wc -l)))
    [[ "$INSTALL_GAMING" == "true" ]] && total_packages=$((total_packages + $(get_gaming_packages | wc -l)))
    [[ "$INSTALL_OPTIONAL" == "true" ]] && total_packages=$((total_packages + $(get_optional_packages | wc -l)))
    
    log_info "Total packages to process: $total_packages"
    
    if [[ "$SKIP_CONFIRMATION" != "true" && "$DRY_RUN" != "true" ]]; then
        echo
        read -p "Continue with installation? (y/N): " -r
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Installation cancelled by user"
            exit 0
        fi
    fi
}

# Main function
main() {
    parse_args "$@"
    init_logging
    
    echo "=== Comprehensive Package Installation for Fedora ==="
    echo "Log file: $LOG_FILE"
    echo "Dotfiles directory: $DOTFILES_DIR"
    echo
    
    check_prerequisites
    show_summary
    
    echo
    log_info "Starting package installation with dnf..."
    
    # Install packages by category
    if [[ "$INSTALL_ESSENTIAL" == "true" ]]; then
        readarray -t essential_packages < <(get_essential_packages)
        install_packages "Essential" "${essential_packages[@]}"
    fi
    
    if [[ "$INSTALL_DEVELOPMENT" == "true" ]]; then
        readarray -t development_packages < <(get_development_packages)
        install_packages "Development" "${development_packages[@]}"
    fi
    
    if [[ "$INSTALL_THEMING" == "true" ]]; then
        readarray -t theming_packages < <(get_theming_packages)
        install_packages "Theming" "${theming_packages[@]}"
    fi
    
    if [[ "$INSTALL_MULTIMEDIA" == "true" ]]; then
        readarray -t multimedia_packages < <(get_multimedia_packages)
        install_packages "Multimedia" "${multimedia_packages[@]}"
    fi
    
    if [[ "$INSTALL_GAMING" == "true" ]]; then
        readarray -t gaming_packages < <(get_gaming_packages)
        install_packages "Gaming" "${gaming_packages[@]}"
    fi
    
    if [[ "$INSTALL_OPTIONAL" == "true" ]]; then
        readarray -t optional_packages < <(get_optional_packages)
        install_packages "Optional" "${optional_packages[@]}"
    fi
    
    echo
    if [[ "$DRY_RUN" == "true" ]]; then
        log_success "Dry run completed - no packages were installed"
    else
        log_success "Package installation completed!"
    fi
    echo "Log file: $LOG_FILE"
    echo
    log_info "To customize packages, edit the get_*_packages() functions in this script"
    log_info "Comment out packages you don't want with # at the beginning of the line"
}

# Run main function
main "$@"
