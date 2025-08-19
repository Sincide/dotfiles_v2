# Hyprland Desktop Environment Configuration
{ config, pkgs, inputs, ... }:

{
  # Enable Hyprland with flake
  programs.hyprland = {
    enable = true;
    package = inputs.hyprland.packages.${pkgs.system}.hyprland;
    xwayland.enable = true;
  };

  # Essential Wayland packages
  environment.systemPackages = with pkgs; [
    # Core Wayland tools
    wayland
    wayland-protocols
    wayland-utils
    wlroots
    
    # Hyprland ecosystem
    hyprpaper
    hyprlock
    hypridle
    hyprpicker
    hyprshot
    
    # Status bar and notifications
    waybar
    dunst
    libnotify
    
    # Application launcher
    rofi-wayland
    
    # Screenshots and screen recording
    grim
    slurp
    swappy
    wf-recorder
    
    # Clipboard
    wl-clipboard
    cliphist
    
    # Authentication agent
    polkit-kde-agent
    
    # File manager
    nemo
    nemo-fileroller
    
    # Terminal
    kitty
    
    # Brightness control
    brightnessctl
    
    # System monitoring
    btop
    htop
    fastfetch
  ];

  # XDG Portal for screen sharing and file dialogs
  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-hyprland
      xdg-desktop-portal-gtk
    ];
  };

  # Display manager configuration
  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${pkgs.greetd.tuigreet}/bin/tuigreet --time --cmd Hyprland";
        user = "greeter";
      };
    };
  };

  # Environment variables for Wayland/Hyprland
  environment.sessionVariables = {
    # Wayland
    WAYLAND_DISPLAY = "wayland-1";
    XDG_SESSION_TYPE = "wayland";
    XDG_SESSION_DESKTOP = "Hyprland";
    XDG_CURRENT_DESKTOP = "Hyprland";
    
    # Qt
    QT_QPA_PLATFORM = "wayland";
    QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
    
    # GTK
    GDK_BACKEND = "wayland,x11";
    
    # Mozilla
    MOZ_ENABLE_WAYLAND = "1";
    
    # SDL
    SDL_VIDEODRIVER = "wayland";
    
    # Java
    _JAVA_AWT_WM_NONREPARENTING = "1";
    
    # Cursor theme
    XCURSOR_THEME = "Bibata-Modern-Classic";
    XCURSOR_SIZE = "24";
  };

  # Security for screen sharing
  security.pam.services.greetd.enableGnomeKeyring = true;
  
  # Fonts for better rendering
  fonts.packages = with pkgs; [
    (nerdfonts.override { fonts = [ "JetBrainsMono" "FiraCode" ]; })
    noto-fonts
    noto-fonts-emoji
    liberation_ttf
    dejavu_fonts
  ];
  
  # Enable font configuration
  fonts.fontconfig = {
    enable = true;
    defaultFonts = {
      monospace = [ "JetBrains Mono Nerd Font" ];
      sansSerif = [ "Noto Sans" ];
      serif = [ "Noto Serif" ];
      emoji = [ "Noto Color Emoji" ];
    };
  };
}