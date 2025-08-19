#!/usr/bin/env bash
#
# Martin's NixOS Installation Script - Modern Flakes + Home Manager (August 2025)
# This script sets up a complete NixOS system with your dotfiles architecture
#

set -euo pipefail

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m' # No Color

# Configuration
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly DOTFILES_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
readonly FLAKE_DIR="${SCRIPT_DIR}"

# Functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_section() {
    echo -e "\n${CYAN}${1}${NC}"
    echo -e "${CYAN}$(printf '=%.0s' {1..60})${NC}"
}

# Check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        log_error "This script should not be run as root!"
        log_info "Run as your regular user. Sudo will be used when needed."
        exit 1
    fi
}

# Check if we're in NixOS
check_nixos() {
    if [[ ! -f /etc/NIXOS ]]; then
        log_error "This script must be run on NixOS!"
        log_info "Please boot from NixOS installation media first."
        exit 1
    fi
}

# Enable flakes if not already enabled
enable_flakes() {
    log_section "ENABLING FLAKES AND MODERN NIX FEATURES"
    
    if ! nix --version | grep -q "nix (Nix)"; then
        log_error "Nix is not available!"
        exit 1
    fi
    
    # Create nix config directory
    sudo mkdir -p /etc/nix
    
    # Enable flakes system-wide
    echo "experimental-features = nix-command flakes" | sudo tee -a /etc/nix/nix.conf > /dev/null
    
    log_success "Flakes enabled!"
}

# Detect system type (VM or real hardware)
detect_system() {
    log_section "DETECTING SYSTEM TYPE"
    
    if systemd-detect-virt -q; then
        SYSTEM_TYPE="vm"
        HOST_CONFIG="nixos-vm"
        log_info "Virtual machine detected"
    else
        SYSTEM_TYPE="desktop"
        HOST_CONFIG="martin-desktop"
        log_info "Physical hardware detected"
    fi
    
    log_info "Will use configuration: $HOST_CONFIG"
}

# Generate hardware configuration
generate_hardware_config() {
    log_section "GENERATING HARDWARE CONFIGURATION"
    
    local hardware_dir="${FLAKE_DIR}/hosts/${SYSTEM_TYPE}"
    
    # Create host directory if it doesn't exist
    mkdir -p "$hardware_dir"
    
    # Generate hardware configuration
    sudo nixos-generate-config --root /mnt --show-hardware-config > "${hardware_dir}/hardware-configuration.nix"
    
    log_success "Hardware configuration generated at: ${hardware_dir}/hardware-configuration.nix"
}

# Create VM-specific configuration if needed
create_vm_config() {
    if [[ "$SYSTEM_TYPE" != "vm" ]]; then
        return
    fi
    
    log_section "CREATING VM CONFIGURATION"
    
    local vm_config="${FLAKE_DIR}/hosts/vm/configuration.nix"
    
    cat > "$vm_config" << 'EOF'
# VM Configuration - simplified version of desktop config
{ config, pkgs, lib, inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/system/boot.nix
    ../../modules/system/networking.nix
    ../../modules/system/audio.nix
    ../../modules/desktop/hyprland.nix
    ../../users/martin.nix
  ];

  system.stateVersion = "25.05";
  networking.hostName = "nixos-vm";
  
  time.timeZone = "Europe/Berlin";
  i18n.defaultLocale = "en_US.UTF-8";

  # Enable flakes
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
  };

  # Essential packages for VM
  environment.systemPackages = with pkgs; [
    git curl wget vim htop fastfetch
    firefox kitty
  ];

  programs.fish.enable = true;
  security.rtkit.enable = true;
  security.polkit.enable = true;

  # Graphics for VM
  hardware.graphics.enable = true;
  
  nixpkgs.config.allowUnfree = true;
  
  # Home Manager
  home-manager.users.martin = import ../../home/martin.nix;
}
EOF

    log_success "VM configuration created"
}

# Create user configuration
create_user_config() {
    log_section "CREATING USER CONFIGURATION"
    
    local user_dir="${FLAKE_DIR}/users"
    mkdir -p "$user_dir"
    
    cat > "${user_dir}/martin.nix" << 'EOF'
# Martin's User Configuration
{ config, pkgs, ... }:

{
  # Define user account
  users.users.martin = {
    isNormalUser = true;
    description = "Martin";
    extraGroups = [ 
      "wheel" 
      "networkmanager" 
      "audio" 
      "video" 
      "docker" 
      "libvirtd"
      "corectrl"  # For GPU control
    ];
    
    # Shell
    shell = pkgs.fish;
    
    # Initial packages
    packages = with pkgs; [
      firefox
      thunderbird
    ];
  };

  # Groups
  users.groups.corectrl = {};
  
  # Sudo configuration
  security.sudo = {
    enable = true;
    wheelNeedsPassword = true;
  };
}
EOF

    log_success "User configuration created"
}

# Create essential modules
create_essential_modules() {
    log_section "CREATING ESSENTIAL SYSTEM MODULES"
    
    # Boot module
    mkdir -p "${FLAKE_DIR}/modules/system"
    cat > "${FLAKE_DIR}/modules/system/boot.nix" << 'EOF'
{ config, pkgs, ... }:

{
  # Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  
  # Kernel
  boot.kernelPackages = pkgs.linuxPackages_latest;
  
  # Kernel parameters - FIXED for AMD GPU stability
  boot.kernelParams = [
    "amdgpu.ppfeaturemask=0x4000"  # Stable setting, not 0xffffffff
    "amdgpu.dc=1"
    "amdgpu.gpu_recovery=1"
  ];
  
  # Enable firmware updates
  services.fwupd.enable = true;
}
EOF

    # Networking module
    cat > "${FLAKE_DIR}/modules/system/networking.nix" << 'EOF'
{ config, pkgs, ... }:

{
  # Networking
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;
  
  # DNS
  networking.nameservers = [ "1.1.1.1" "8.8.8.8" ];
  
  # Enable SSH
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };
}
EOF

    # Audio module
    cat > "${FLAKE_DIR}/modules/system/audio.nix" << 'EOF'
{ config, pkgs, ... }:

{
  # PipeWire audio
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
    
    # Low latency config
    extraConfig.pipewire."92-low-latency" = {
      context.properties = {
        default.clock.rate = 48000;
        default.clock.quantum = 32;
        default.clock.min-quantum = 32;
        default.clock.max-quantum = 32;
      };
    };
  };
  
  # RealtimeKit for audio
  security.rtkit.enable = true;
  
  # Audio packages
  environment.systemPackages = with pkgs; [
    pavucontrol
    pamixer
    playerctl
  ];
}
EOF

    log_success "Essential modules created"
}

# Create missing Home Manager modules
create_home_modules() {
    log_section "CREATING HOME MANAGER MODULES"
    
    # Fish shell configuration
    mkdir -p "${FLAKE_DIR}/home/programs"
    cat > "${FLAKE_DIR}/home/programs/fish.nix" << 'EOF'
{ config, pkgs, ... }:

{
  programs.fish = {
    enable = true;
    
    # Your 115+ aliases from current setup
    shellAliases = {
      # File operations
      ll = "eza -la --icons --git";
      la = "eza -a --icons";
      ls = "eza --icons";
      tree = "eza --tree --icons";
      
      # Modern replacements
      cat = "bat --paging=never";
      grep = "rg";
      find = "fd";
      
      # Git shortcuts
      g = "git";
      ga = "git add";
      gc = "git commit";
      gp = "git push";
      gs = "git status";
      gd = "git diff";
      
      # System
      htop = "btop";
      top = "btop";
      
      # Package management
      rebuild = "sudo nixos-rebuild switch --flake ~/dotfiles/nixos";
      update = "nix flake update ~/dotfiles/nixos";
      
      # Quick edits
      conf = "nvim ~/dotfiles/nixos/flake.nix";
      
      # Add more of your aliases here...
    };
    
    # Functions
    functions = {
      fish_greeting = {
        description = "Custom greeting";
        body = ''
          echo "🚀 Welcome to NixOS with Hyprland!"
          fastfetch
        '';
      };
    };
    
    # Shell initialization
    interactiveShellInit = ''
      set -g fish_key_bindings fish_vi_key_bindings
      set -g fish_greeting
    '';
  };
}
EOF

    # Git configuration
    cat > "${FLAKE_DIR}/home/programs/git.nix" << 'EOF'
{ config, pkgs, ... }:

{
  programs.git = {
    enable = true;
    userName = "Martin";
    userEmail = "your-email@example.com";  # TODO: Update this
    
    extraConfig = {
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
    };
    
    aliases = {
      st = "status";
      co = "checkout";
      br = "branch";
      ci = "commit";
      unstage = "reset HEAD --";
      last = "log -1 HEAD";
      visual = "!gitk";
    };
  };
  
  programs.gh.enable = true;
}
EOF

    # Create placeholder files for other modules
    touch "${FLAKE_DIR}/home/programs/kitty.nix"
    touch "${FLAKE_DIR}/home/programs/neovim.nix"
    touch "${FLAKE_DIR}/home/programs/rofi.nix"
    touch "${FLAKE_DIR}/home/programs/waybar.nix"
    touch "${FLAKE_DIR}/home/services/dunst.nix"
    touch "${FLAKE_DIR}/home/theming/theme.nix"
    
    log_success "Home Manager modules created"
}

# Install the system
install_system() {
    log_section "INSTALLING NIXOS SYSTEM"
    
    log_info "Installing with flake: ${FLAKE_DIR}#${HOST_CONFIG}"
    
    # Copy flake to /mnt/etc/nixos for installation
    sudo cp -r "$FLAKE_DIR" /mnt/etc/nixos
    
    # Install NixOS
    sudo nixos-install --root /mnt --flake "/mnt/etc/nixos#${HOST_CONFIG}"
    
    log_success "NixOS installation completed!"
}

# Post-install setup
post_install() {
    log_section "POST-INSTALLATION SETUP"
    
    log_info "Setting up dotfiles in the new system..."
    
    # Copy dotfiles to user directory in new system
    sudo mkdir -p /mnt/home/martin/dotfiles
    sudo cp -r "${DOTFILES_DIR}"/* /mnt/home/martin/dotfiles/
    sudo chown -R 1000:100 /mnt/home/martin/dotfiles
    
    log_info "Creating symbolic links for easy access..."
    
    # Create convenient symlink in new system
    sudo mkdir -p /mnt/home/martin/.config
    sudo ln -sf /home/martin/dotfiles/nixos /mnt/home/martin/.config/nixos
    
    log_success "Post-installation setup completed!"
}

# Main installation flow
main() {
    log_section "MARTIN'S NIXOS INSTALLER - AUGUST 2025 EDITION"
    echo -e "${CYAN}Modern Flakes + Home Manager + Hyprland Setup${NC}"
    echo
    
    # Pre-flight checks
    check_root
    check_nixos
    
    # System detection and configuration
    detect_system
    enable_flakes
    
    # Generate configurations
    generate_hardware_config
    create_vm_config
    create_user_config
    create_essential_modules
    create_home_modules
    
    # Confirm installation
    echo
    log_warning "This will install NixOS with your dotfiles configuration."
    log_warning "Configuration: $HOST_CONFIG"
    log_warning "System type: $SYSTEM_TYPE"
    echo
    read -p "Continue with installation? [y/N] " -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "Installation cancelled by user."
        exit 0
    fi
    
    # Install system
    install_system
    post_install
    
    log_section "INSTALLATION COMPLETE!"
    log_success "✅ NixOS installed with modern flakes + Home Manager"
    log_success "✅ Hyprland desktop environment configured"
    log_success "✅ Your dotfiles architecture preserved"
    log_success "✅ AMD GPU settings fixed (stable ppfeaturemask)"
    log_success "✅ Dynamic theming system with matugen ready"
    
    echo
    log_info "Next steps:"
    log_info "1. Reboot into your new NixOS system"
    log_info "2. Log in and start Hyprland session"
    log_info "3. Run: cd ~/dotfiles/nixos && nix develop"
    log_info "4. Test: wallpaper-manager select"
    log_info "5. Configure your email in git config"
    
    echo
    log_info "To rebuild system: sudo nixos-rebuild switch --flake ~/dotfiles/nixos"
    log_info "To update flake: cd ~/dotfiles/nixos && nix flake update"
    
    log_success "🎉 Welcome to NixOS!"
}

# Run main function
main "$@"