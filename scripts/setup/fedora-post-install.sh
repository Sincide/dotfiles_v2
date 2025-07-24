#!/bin/bash

# Fedora Hyprland Post-Install Script
# Comprehensive setup for Hyprland desktop environment on Fedora
# Author: Martin's Dotfiles - Fedora Port

set -euo pipefail

# Configuration
readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/fedora-post-install_$(date +%Y%m%d_%H%M%S).log"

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

# Initialize logging
init_logging() {
    mkdir -p "$LOG_DIR"
    echo "Starting Fedora post-install setup - $(date)" >> "$LOG_FILE"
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
    
    # Check if running on Fedora
    if [[ ! -f /etc/fedora-release ]]; then
        log_error "Not running on Fedora Linux"
        exit 1
    fi
    
    # Check sudo access
    if ! sudo -v &>/dev/null; then
        log_error "No sudo access"
        exit 1
    fi
    
    # Check dnf
    if ! command -v dnf &>/dev/null; then
        log_error "dnf is not available"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Setup repositories
setup_repositories() {
    log_section "Setting up Repositories"
    
    # Enable RPM Fusion repositories
    log_info "Enabling RPM Fusion repositories..."
    sudo dnf install -y \
        "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
        "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm"
    
    # Enable solopasha/hyprland COPR
    log_info "Enabling solopasha/hyprland COPR repository..."
    sudo dnf copr enable -y solopasha/hyprland
    
    # Note: Flathub setup moved to after flatpak installation
    
    # Update package cache
    log_info "Updating package cache..."
    sudo dnf makecache
    
    log_success "Repositories setup completed"
}

# Install packages from array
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
    
    # Install all packages at once for better dependency resolution
    log_info "Installing $category packages..."
    if sudo dnf install -y "${packages[@]}"; then
        installed_count=${#packages[@]}
        log_success "$category: All $installed_count packages installed successfully"
    else
        log_warning "Batch installation failed, trying individual packages..."
        for package in "${packages[@]}"; do
            log_info "Installing: $package"
            
            # Check if already installed
            if dnf list installed "$package" &>/dev/null; then
                log_success "$package is already installed"
                installed_count=$((installed_count + 1))
                continue
            fi
            
            # Install individual package
            if sudo dnf install -y "$package"; then
                log_success "$package installed successfully"
                installed_count=$((installed_count + 1))
            else
                log_error "Failed to install: $package"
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

# Essential System Packages
get_essential_packages() {
    local packages=(
        # Base system tools
        "@development-tools"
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
        "flatpak"
        
        # Network and system utilities
        "NetworkManager"
        "network-manager-applet"
        "bluez"
        "bluez-tools"
        "openssh"
        "rsync"
        
        # Audio - PipeWire stack
        "pipewire"
        "pipewire-alsa"
        "pipewire-pulse"
        "pipewire-jack-audio-connection-kit"
        "wireplumber"
        "pavucontrol"
        "pulseaudio-utils"  # for pactl
        
        # Wayland core
        "wayland"
        "wayland-protocols"
        "xorg-x11-server-Xwayland"
        "xorg-x11-utils"  # for xlsclients equivalent
        "qt5-qtwayland"
        "qt6-qtwayland"
        
        # Hyprland ecosystem (from COPR)
        "hyprland"
        "waybar"
        "dunst"
        "fuzzel"
        "grim"
        "slurp"
        "swappy"
        "wl-clipboard"
        "polkit-gnome"
        "swww"           # From COPR
        "cliphist"       # From COPR
        "nwg-look"       # From COPR
        "matugen"        # From COPR
        "hyprpaper"      # From COPR
        "hyprpicker"     # From COPR
        "hyprshot"       # From COPR
        "hypridle"       # From COPR
        "hyprlock"       # From COPR
        "pyprland"       # Hyprland extensions (From COPR)
        "eww-git"        # Widget system (From COPR)
        "satty"          # Screenshot annotation (From COPR)
        "mpvpaper"       # Video wallpapers (From COPR)
        
        # Fonts
        "jetbrains-mono-fonts"
        "google-noto-fonts-common"
        "google-noto-emoji-fonts"
        "liberation-fonts"
        "dejavu-fonts-all"
        
        # File management
        "ranger"
        "nemo"
        "nemo-fileroller"
        "cinnamon-desktop"
        "tumbler"
        "file-roller"
        
        # Text editors
        "nano"
        "vim"
        "micro"
        
        # System monitoring
        "lm_sensors"
        "acpid"
        "upower"
        
        # Media control
        "pamixer"
        "playerctl"
        
        # Brightness control
        "brightnessctl"
        
        # Notifications
        "libnotify"
        
        # Archive support
        "p7zip"
        "p7zip-plugins"
        "unrar"  # From RPM Fusion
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
        "cargo"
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
        "gh"  # GitHub CLI
        "lazygit"
        
        # Text editors and IDEs
        "neovim"
        # cursor-bin needs manual installation
        
        # Development tools
        "ripgrep"
        "fd-find"
        "fzf"
        "eza"
        "bat"
        "zoxide"
        "jq"
        
        # Container tools
        "docker-ce"
        "docker-compose"
        "podman"
        
        # Network tools
        "wireshark"
        "nmap"
        "tcpdump"
        
        # Terminal tools
        "kitty"
        "fish"
        "tmux"
        "zellij"
        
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
        # Image tools
        "ImageMagick"
        "feh"
        
        # Icon themes
        "papirus-icon-theme"
        
        # GTK themes
        "arc-gtk-theme"
        "materia-gtk-theme"
        "adw-gtk-theme"
        
        # Cursor themes
        "bibata-cursor-theme"
        "capitaine-cursors"
        
        # Font management
        "fontconfig"
        "font-manager"
        
        # Additional fonts
        "fira-code-fonts"
        "fontawesome-fonts"
        "google-roboto-fonts"
        "ubuntu-family-fonts"
        "inter-fonts"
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
        
        # Audio visualizer
        "cava"
        
        # Wallpaper tools (from COPR)
        "waypaper"      # From COPR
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
        "gstreamer1-plugins-bad-free"
        "gstreamer1-plugins-ugly"  # From RPM Fusion
        "webp-pixbuf-loader"
        "yt-dlp"
        
        # Media information
        "libmediainfo"
        "mediainfo"
        
        # Additional media players
        "vlc"  # From RPM Fusion
        "celluloid"
    )
    printf '%s\n' "${packages[@]}"
}

# Gaming Packages
get_gaming_packages() {
    local packages=(
        # Essential gaming
        "steam"      # From RPM Fusion
        "gamemode"
        "mangohud"
        "wine"
        "winetricks"
        
        # Gaming tools
        "vkd3d"
        "corectrl"
        
        # Performance monitoring
        "radeontop"
        
        # Graphics diagnostics
        "mesa-utils"      # Provides glxinfo
        "vulkan-tools"    # Provides vulkaninfo
        
        # Monitor control
        "ddcutil"         # For external monitor brightness control
    )
    printf '%s\n' "${packages[@]}"
}

# Optional Packages
get_optional_packages() {
    local packages=(
        # Communication (Flatpak alternatives available)
        "telegram-desktop"
        
        # System & Network
        "rclone"
        "qemu"
        "virt-manager"
        "putty"
        "filezilla"
        "remmina"
        "cpu-x"
        "rsync"
        "gnome-disk-utility"
    )
    printf '%s\n' "${packages[@]}"
}

# Install Flatpak applications
install_flatpaks() {
    log_section "Installing Flatpak Applications"
    
    # Setup Flathub repository first
    log_info "Setting up Flathub repository..."
    if ! flatpak remote-list | grep -q flathub; then
        flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
        log_success "Flathub repository added"
    else
        log_success "Flathub repository already configured"
    fi
    
    local flatpaks=(
        "com.discordapp.Discord"
        "org.signal.Signal"
        "com.bitwarden.desktop"
        "net.filebot.FileBot"
        "com.brave.Browser"
    )
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN - Would install Flatpaks:"
        for app in "${flatpaks[@]}"; do
            echo "  • $app"
        done
        return 0
    fi
    
    for app in "${flatpaks[@]}"; do
        log_info "Installing Flatpak: $app"
        if flatpak install -y flathub "$app"; then
            log_success "$app installed successfully"
        else
            log_warning "Failed to install Flatpak: $app"
        fi
    done
}

# Manual installations
manual_installations() {
    log_section "Manual Installations"
    
    # Ollama
    log_info "Installing Ollama..."
    if command -v ollama &>/dev/null; then
        log_success "Ollama is already installed"
    else
        curl -fsSL https://ollama.ai/install.sh | sh
        log_success "Ollama installed"
    fi
    
    # Docker CE repository
    log_info "Setting up Docker CE repository..."
    sudo dnf config-manager --add-repo https://download.docker.com/linux/fedora/docker-ce.repo
    
    log_info "Manual installations completed"
    log_warning "Additional manual steps may be needed for:"
    log_warning "  - cursor-bin: Download AppImage from official site"
    log_warning "  - pokemon-colorscripts: Clone from GitHub"
    log_warning "  - dxvk: Manual install from GitHub releases"
}

# Show usage
show_usage() {
    cat << EOF
Usage: $SCRIPT_NAME [OPTIONS]

Fedora Hyprland post-install setup script.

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

DESCRIPTION:
    This script sets up a complete Hyprland desktop environment on Fedora
    using official repositories, RPM Fusion, and the solopasha/hyprland COPR.

CATEGORIES:
    • Essential:    Hyprland, Wayland, audio, fonts, core tools
    • Development:  Programming languages, tools, containers
    • Theming:      GTK themes, icons, cursors, fonts
    • Multimedia:   Media players, codecs, tools
    • Gaming:       Steam, Wine, gaming utilities
    • Optional:     Communication, utilities, virtualization

EXAMPLES:
    $SCRIPT_NAME                           # Full installation
    $SCRIPT_NAME --no-gaming --no-optional # Skip gaming and optional
    $SCRIPT_NAME -n                        # Dry run
    $SCRIPT_NAME -y                        # Install without confirmations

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
    log_info "Repositories: Official, RPM Fusion, solopasha/hyprland COPR, Flathub"
    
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
    
    echo "=== Fedora Hyprland Post-Install Setup ==="
    echo "Log file: $LOG_FILE"
    echo "Dotfiles directory: $DOTFILES_DIR"
    echo
    
    check_prerequisites
    show_summary
    
    if [[ "$DRY_RUN" != "true" ]]; then
        setup_repositories
    fi
    
    echo
    log_info "Starting package installation..."
    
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
    
    # Install Flatpaks and manual items
    if [[ "$DRY_RUN" != "true" ]]; then
        install_flatpaks
        manual_installations
    fi
    
    echo
    if [[ "$DRY_RUN" == "true" ]]; then
        log_success "Dry run completed - no packages were installed"
    else
        log_success "Fedora Hyprland setup completed!"
        echo
        log_info "Next steps:"
        log_info "  1. Reboot to load new services"
        log_info "  2. Log out and select Hyprland session"
        log_info "  3. Configure dotfiles with your existing scripts"
        log_info "  4. Set up Ollama models: ollama pull llama3.2"
        echo
        log_warning "Manual installs still needed:"
        log_warning "  - cursor-bin: Download AppImage from official site"
        log_warning "  - pokemon-colorscripts: git clone https://github.com/phoneybadger/pokemon-colorscripts"
        log_warning "  - pipes.sh: git clone https://github.com/pipeseroni/pipes.sh"
        log_warning "  - dxvk-bin: Download from GitHub releases (for gaming)"
    fi
    echo "Log file: $LOG_FILE"
}

# Run main function
main "$@"