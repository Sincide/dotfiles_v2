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

# Check if repository exists
repo_exists() {
    local repo_name="$1"
    [[ -f "/etc/yum.repos.d/${repo_name}.repo" ]]
}

# Setup repositories
setup_repositories() {
    log_section "Setting up Repositories"
    
    # Enable RPM Fusion repositories
    log_info "Enabling RPM Fusion repositories..."
    
    # RPM Fusion Free
    if ! repo_exists "rpmfusion-free-release"; then
        log_info "Installing RPM Fusion Free repository..."
        if sudo dnf install -y "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm"; then
            log_success "RPM Fusion Free repository installed"
        else
            log_warning "Failed to install RPM Fusion Free repository"
        fi
    else
        log_success "RPM Fusion Free repository already exists"
    fi
    
    # RPM Fusion Non-Free
    if ! repo_exists "rpmfusion-nonfree-release"; then
        log_info "Installing RPM Fusion Non-Free repository..."
        if sudo dnf install -y "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm"; then
            log_success "RPM Fusion Non-Free repository installed"
        else
            log_warning "Failed to install RPM Fusion Non-Free repository"
        fi
    else
        log_success "RPM Fusion Non-Free repository already exists"
    fi
    
    # Enable solopasha/hyprland COPR
    log_info "Enabling solopasha/hyprland COPR repository..."
    if ! repo_exists "_copr:copr.fedorainfracloud.org:solopasha:hyprland"; then
        log_info "Enabling COPR repository..."
        set +e  # Don't exit on error
        if sudo dnf copr enable -y solopasha/hyprland 2>/dev/null; then
            log_success "solopasha/hyprland COPR enabled successfully"
        else
            log_error "Failed to enable solopasha/hyprland COPR - some packages may not be available"
            log_warning "Continuing without COPR repository..."
        fi
        set -e
    else
        log_success "solopasha/hyprland COPR already enabled"
    fi
    
    # Note: Flathub setup moved to after flatpak installation
    
    # Update package cache
    log_info "Updating package cache..."
    sudo dnf makecache
    
    log_success "Repositories setup completed"
}

# Filter out commented and empty packages
filter_packages() {
    local input_array=("$@")
    local filtered=()
    
    for pkg in "${input_array[@]}"; do
        # Skip empty lines, comments, and whitespace-only entries
        if [[ -n "$pkg" ]] && [[ "$pkg" != \#* ]] && [[ "$pkg" =~ [^[:space:]] ]]; then
            # Remove inline comments
            pkg=$(echo "$pkg" | sed 's/[[:space:]]*#.*$//')
            # Trim whitespace
            pkg=$(echo "$pkg" | xargs)
            if [[ -n "$pkg" ]]; then
                filtered+=("$pkg")
            fi
        fi
    done
    
    printf '%s\n' "${filtered[@]}"
}

# Install packages from array
install_packages() {
    local category="$1"
    shift
    local input_packages=("$@")
    
    # Filter out commented packages
    local packages=()
    readarray -t packages < <(filter_packages "${input_packages[@]}")
    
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
    
    # Try batch installation first (disable exit on error temporarily)
    set +e
    log_info "Installing $category packages (${#packages[@]} packages - this may take several minutes)..."
    echo "📦 Packages: ${packages[*]:0:5}$([ ${#packages[@]} -gt 5 ] && echo ' ...')" 
    
    # Run dnf with progress indicator
    local batch_result
    {
        sudo dnf install -y "${packages[@]}" &
        local dnf_pid=$!
        
        # Simple progress dots
        while kill -0 $dnf_pid 2>/dev/null; do
            echo -n "."
            sleep 2
        done
        wait $dnf_pid
        batch_result=$?
        echo  # New line after dots
    }
    set -e
    
    if [[ $batch_result -eq 0 ]]; then
        installed_count=${#packages[@]}
        log_success "$category: All $installed_count packages installed successfully"
        return 0
    fi
    
    # Batch failed, try individual packages
    log_warning "Batch installation failed, trying individual packages..."
    for package in "${packages[@]}"; do
        # Skip empty packages
        [[ -z "$package" ]] && continue
        
        log_info "Installing: $package"
        
        # Check if already installed
        if dnf list installed "$package" &>/dev/null; then
            log_success "$package is already installed"
            installed_count=$((installed_count + 1))
            continue
        fi
        
        # Install individual package (disable exit on error)
        set +e
        local install_result
        echo -n "  \u2192 $package... "
        sudo dnf install -y "$package" >/dev/null 2>&1
        install_result=$?
        set -e
        
        if [[ $install_result -eq 0 ]]; then
            echo "\u2713"
            installed_count=$((installed_count + 1))
        else
            echo "\u2717 FAILED"
            failed_packages+=("$package")
        fi
    done
    
    echo
    log_success "$category: $installed_count/${#packages[@]} packages processed"
    
    if [[ ${#failed_packages[@]} -gt 0 ]]; then
        log_warning "Failed packages in $category:"
        for pkg in "${failed_packages[@]}"; do
            echo "  ✗ $pkg"
        done
        # Return non-zero if there were failures
        return 1
    fi
    
    # Return success if all packages installed
    return 0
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
        "wayland-devel"
        "wayland-protocols-devel"
        "xorg-x11-server-Xwayland"
        
        # X11 utilities (individual packages since xorg-x11-utils was split)
        "xwininfo"
        "xdpyinfo"
        "xlsclients"
        "xprop"
        
        # Qt Wayland support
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
        "hyprpolkitagent"   # Hyprland's own polkit agent (From COPR)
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
        "gh"
        
        # Text editors and IDEs
        "neovim"
        
        # Development tools
        "ripgrep"
        "fd-find"
        "fzf"
        "eza"
        "bat"
        "zoxide"
        "jq"
        
        # Container tools
        "moby-engine"
        "docker-compose"
        "podman"
        
        # Network tools
        "wireshark"      # Network analyzer GUI
        "nmap"
        "tcpdump"
        
        # Terminal tools
        "kitty"
        "fish"
        "tmux"
        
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
        "arc-theme"
        "materia-gtk-theme"
        "adw-gtk3-theme"
        
        # Cursor themes (limited availability in Fedora)
        "adwaita-cursor-theme"
        # Note: bibata-cursor-theme and capitaine-cursors not available
        
        # Font management
        "fontconfig"
        
        # Additional fonts
        "fira-code-fonts"
        "fontawesome-fonts"
        "google-roboto-fonts"
        # "ubuntu-family-fonts"  # Not available in Fedora
        "rsms-inter-fonts"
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
        "gstreamer1-plugins-ugly-free"
        "webp-pixbuf-loader"
        "yt-dlp"
        
        # Media information
        "libmediainfo"
        "mediainfo"
        
        # Additional media players
        "vlc"
        "celluloid"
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
        "vkd3d"
        "corectrl"
        
        # Performance monitoring
        "radeontop"
        
        # Graphics diagnostics
        "mesa-demos"     # Contains glxinfo, eglinfo
        "vulkan-tools"
        
        # Monitor control
        "ddcutil"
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
    
    # Verify flatpak is available
    if ! command -v flatpak &>/dev/null; then
        log_error "Flatpak not found - skipping Flatpak applications"
        return 1
    fi
    
    # Setup Flathub repository first
    log_info "Setting up Flathub repository..."
    set +e  # Don't exit on error
    if ! flatpak remote-list --user 2>/dev/null | grep -q flathub; then
        if flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo 2>/dev/null; then
            log_success "Flathub repository added (user)"
        elif sudo flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo 2>/dev/null; then
            log_success "Flathub repository added (system)"
        else
            log_warning "Failed to add Flathub repository"
            set -e
            return 1
        fi
    else
        log_success "Flathub repository already configured"
    fi
    set -e
    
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
        set +e  # Don't exit on error
        # Try user install first, then system install
        if flatpak install --user -y flathub "$app" 2>/dev/null; then
            log_success "$app installed successfully (user)"
        elif sudo flatpak install --system -y flathub "$app" 2>/dev/null; then
            log_success "$app installed successfully (system)"
        else
            log_warning "Failed to install Flatpak: $app"
        fi
        set -e
    done
}

# Manual installations
manual_installations() {
    log_section "Manual Installations"
    
    # Ollama - Secure installation
    log_info "Installing Ollama..."
    if command -v ollama &>/dev/null; then
        log_success "Ollama is already installed"
    else
        log_info "Downloading Ollama installer..."
        local install_script="/tmp/ollama-install.sh"
        
        # Download script securely
        if curl -fsSL https://ollama.ai/install.sh -o "$install_script"; then
            # Basic verification - check if it looks like a shell script
            if file "$install_script" | grep -q "shell script"; then
                log_info "Executing Ollama installer..."
                chmod +x "$install_script"
                if "$install_script"; then
                    log_success "Ollama installed successfully"
                else
                    log_error "Ollama installation failed"
                fi
            else
                log_error "Downloaded file doesn't appear to be a shell script"
            fi
            rm -f "$install_script"
        else
            log_error "Failed to download Ollama installer"
        fi
    fi
    
    # Note: Using moby-engine from Fedora repos instead of Docker CE
    
    log_info "Manual installations completed"
    log_warning "Additional manual steps may be needed for:"
    log_warning "  - cursor-bin: Download AppImage from official site"
    log_warning "  - pokemon-colorscripts: git clone https://github.com/phoneybadger/pokemon-colorscripts"
    log_warning "  - pipes.sh: git clone https://github.com/pipeseroni/pipes.sh"
    log_warning "  - dxvk-bin: Download from GitHub releases (for gaming)"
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
    
    # Track installation success
    local failed_categories=()
    local successful_categories=()
    
    # Install packages by category
    if [[ "$INSTALL_ESSENTIAL" == "true" ]]; then
        readarray -t essential_packages < <(get_essential_packages)
        if install_packages "Essential" "${essential_packages[@]}"; then
            successful_categories+=("Essential")
        else
            failed_categories+=("Essential")
            log_error "Essential packages installation had failures"
        fi
    fi
    
    if [[ "$INSTALL_DEVELOPMENT" == "true" ]]; then
        readarray -t development_packages < <(get_development_packages)
        if install_packages "Development" "${development_packages[@]}"; then
            successful_categories+=("Development")
        else
            failed_categories+=("Development")
        fi
    fi
    
    if [[ "$INSTALL_THEMING" == "true" ]]; then
        readarray -t theming_packages < <(get_theming_packages)
        if install_packages "Theming" "${theming_packages[@]}"; then
            successful_categories+=("Theming")
        else
            failed_categories+=("Theming")
        fi
    fi
    
    if [[ "$INSTALL_MULTIMEDIA" == "true" ]]; then
        readarray -t multimedia_packages < <(get_multimedia_packages)
        if install_packages "Multimedia" "${multimedia_packages[@]}"; then
            successful_categories+=("Multimedia")
        else
            failed_categories+=("Multimedia")
        fi
    fi
    
    if [[ "$INSTALL_GAMING" == "true" ]]; then
        readarray -t gaming_packages < <(get_gaming_packages)
        if install_packages "Gaming" "${gaming_packages[@]}"; then
            successful_categories+=("Gaming")
        else
            failed_categories+=("Gaming")
        fi
    fi
    
    if [[ "$INSTALL_OPTIONAL" == "true" ]]; then
        readarray -t optional_packages < <(get_optional_packages)
        if install_packages "Optional" "${optional_packages[@]}"; then
            successful_categories+=("Optional")
        else
            failed_categories+=("Optional")
        fi
    fi
    
    # Install Flatpaks and manual items (only if not dry run)
    if [[ "$DRY_RUN" != "true" ]]; then
        # Check if flatpak was installed successfully before trying Flatpak apps
        if command -v flatpak &>/dev/null; then
            if install_flatpaks; then
                successful_categories+=("Flatpak")
            else
                failed_categories+=("Flatpak")
            fi
        else
            log_warning "Flatpak not available - skipping Flatpak applications"
            failed_categories+=("Flatpak")
        fi
        
        if manual_installations; then
            successful_categories+=("Manual")
        else
            failed_categories+=("Manual")
        fi
    fi
    
    echo
    if [[ "$DRY_RUN" == "true" ]]; then
        log_success "Dry run completed - no packages were installed"
    else
        # Show installation summary
        log_section "Installation Summary"
        
        if [[ ${#successful_categories[@]} -gt 0 ]]; then
            log_success "Successfully installed categories: ${successful_categories[*]}"
        fi
        
        if [[ ${#failed_categories[@]} -gt 0 ]]; then
            log_warning "Categories with failures: ${failed_categories[*]}"
            log_warning "Check the log file for details: $LOG_FILE"
        fi
        
        if [[ ${#failed_categories[@]} -eq 0 ]]; then
            log_success "🎉 Fedora Hyprland setup completed successfully!"
        else
            log_warning "⚠️ Fedora Hyprland setup completed with some failures"
        fi
        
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
        log_warning "  - zellij: Terminal multiplexer - cargo install zellij"
        log_warning "  - font-manager: Font management GUI - not available in Fedora repos"
    fi
    echo "Log file: $LOG_FILE"
}

# Run main function
main "$@"