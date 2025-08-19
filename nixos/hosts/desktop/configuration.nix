# Martin's Desktop Configuration - NixOS 25.05 + Flakes
{ config, pkgs, lib, inputs, ... }:

{
  imports = [
    # Hardware configuration
    ./hardware-configuration.nix
    
    # Modular configuration
    ../../modules/system/boot.nix
    ../../modules/system/networking.nix
    ../../modules/system/audio.nix
    ../../modules/system/graphics.nix
    ../../modules/system/gaming.nix
    ../../modules/system/virtualization.nix
    ../../modules/system/services.nix
    
    # Desktop environment
    ../../modules/desktop/hyprland.nix
    ../../modules/desktop/theming.nix
    
    # Development environment
    ../../modules/development/languages.nix
    ../../modules/development/containers.nix
    ../../modules/development/ai.nix
    
    # User configuration
    ../../users/martin.nix
  ];

  # System configuration
  system.stateVersion = "25.05";
  
  # Hostname
  networking.hostName = "martin-desktop";
  
  # Locale and timezone
  time.timeZone = "Europe/Berlin";  # Adjust to your timezone
  i18n.defaultLocale = "en_US.UTF-8";
  
  # Console configuration
  console = {
    font = "Lat2-Terminus16";
    keyMap = "us";  # Adjust to your keyboard layout
  };

  # Enable flakes and modern Nix features
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    trusted-users = [ "root" "martin" ];
  };
  
  # Automatic garbage collection
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };
  
  # System-wide packages (essential only - user packages go in Home Manager)
  environment.systemPackages = with pkgs; [
    # Essential system tools
    git
    curl
    wget
    vim
    htop
    tree
    unzip
    p7zip
    
    # Network tools
    networkmanager-openvpn
    
    # Hardware tools
    pciutils
    usbutils
    lshw
    
    # Development essentials
    gcc
    gnumake
  ];
  
  # Shell configuration
  programs.fish.enable = true;
  users.defaultUserShell = pkgs.fish;
  
  # Security and permissions
  security.rtkit.enable = true;
  security.polkit.enable = true;
  
  # Hardware acceleration
  hardware.graphics = {
    enable = true;
    enable32Bit = true;  # For 32-bit applications
    
    # AMD GPU specific
    extraPackages = with pkgs; [
      amdvlk
      rocm-opencl-icd
      rocm-opencl-runtime
    ];
    
    # 32-bit support
    extraPackages32 = with pkgs.driversi686Linux; [
      amdvlk
    ];
  };
  
  # Kernel parameters - FIXED for your AMD GPU issues
  boot.kernelParams = [
    "amdgpu.ppfeaturemask=0x4000"  # Stable GPU settings (not 0xffffffff)
    "amdgpu.dc=1"                  # Enable display core
    "amdgpu.gpu_recovery=1"        # Enable GPU recovery
  ];
  
  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;
  
  # Home Manager integration for user martin
  home-manager.users.martin = import ../../home/martin.nix;
}