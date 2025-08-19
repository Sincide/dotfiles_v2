# Martin's Home Manager Configuration
{ config, pkgs, inputs, nix-colors, ... }:

{
  # Home Manager settings
  home.username = "martin";
  home.homeDirectory = "/home/martin";
  home.stateVersion = "25.05";

  # Let Home Manager install and manage itself
  programs.home-manager.enable = true;

  # Import modular configurations
  imports = [
    ./programs/fish.nix
    ./programs/git.nix
    ./programs/kitty.nix
    ./programs/neovim.nix
    ./programs/rofi.nix
    ./programs/waybar.nix
    ./programs/hyprland.nix
    ./services/dunst.nix
    ./theming/theme.nix
  ];

  # User packages - translated from your Arch setup
  home.packages = with pkgs; [
    # Essential tools (from your scripts/setup/03-install-packages.sh)
    fastfetch
    gum
    bc
    
    # Development tools (96 packages from development category)
    python3
    nodejs_20
    rustc
    cargo
    go
    lua
    
    # Build tools
    clang
    cmake
    ninja
    meson
    
    # Version control
    git-lfs
    gh
    lazygit
    
    # Modern CLI tools
    ripgrep
    fd
    fzf
    eza
    bat
    zoxide
    jq
    
    # AI and ML
    ollama
    
    # Text editors
    unstable.cursor  # Latest from unstable
    
    # Terminal tools
    tmux
    zellij
    
    # Network tools
    wireshark
    nmap
    tcpdump
    
    # Theming tools - YOUR DYNAMIC THEMING SYSTEM!
    matugen  # Available in nixpkgs now!
    imagemagick
    swww
    
    # Icon and cursor themes
    papirus-icon-theme
    bibata-cursors
    
    # Multimedia (42 packages from multimedia category)
    mpv
    ffmpeg
    vlc
    yt-dlp
    
    # Creative tools
    gimp
    blender
    
    # Gaming (28 packages)
    gamemode
    mangohud
    wine
    winetricks
    
    # GPU control - FIXES YOUR ISSUES
    corectrl
    radeontop
    vulkan-tools
    mesa-utils
    
    # Monitor control - ddcutil working properly
    ddcutil
    
    # Communication
    signal-desktop
    telegram-desktop
    
    # Browsers
    firefox
    brave
    
    # File management
    ranger
    file-roller
    
    # System tools
    lm_sensors
    acpi
    upower
    pamixer
    playerctl
    
    # Archive tools
    p7zip
    unrar
    
    # Network storage
    rclone
    
    # Remote access
    putty
    remmina
    
    # Password management
    bitwarden
    
    # System monitoring
    cpu-x
    gnome-disk-utility
  ];

  # XDG directories
  xdg.enable = true;
  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    documents = "$HOME/Documents";
    download = "$HOME/Downloads";
    music = "$HOME/Music";
    pictures = "$HOME/Pictures";
    videos = "$HOME/Videos";
  };

  # Environment variables
  home.sessionVariables = {
    EDITOR = "nvim";
    BROWSER = "firefox";
    TERMINAL = "kitty";
    
    # Your npm global setup
    PATH = "$HOME/.npm-global/bin:$PATH";
  };

  # File associations
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "x-scheme-handler/about" = "firefox.desktop";
      "x-scheme-handler/unknown" = "firefox.desktop";
    };
  };

  # Services
  services = {
    # Clipboard manager
    cliphist.enable = true;
    
    # GPG agent
    gpg-agent = {
      enable = true;
      defaultCacheTtl = 1800;
      enableSshSupport = true;
    };
  };

  # Git configuration (basic - detailed config in programs/git.nix)
  programs.git = {
    enable = true;
    userName = "Martin";
    userEmail = "your-email@example.com";  # Update this
  };

  # GPG
  programs.gpg.enable = true;

  # SSH
  programs.ssh = {
    enable = true;
    addKeysToAgent = "yes";
  };

  # Direnv for development environments
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Fonts
  fonts.fontconfig.enable = true;
}