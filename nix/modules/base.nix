{ config, lib, pkgs, ... }:
{
  # Global Nix settings
  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store = true;
    };
  };

  # Unfree packages: required for Brave, Steam, codecs, etc.
  nixpkgs.config.allowUnfree = true;

  # Networking
  networking.networkmanager.enable = true;

  # Audio (sound.enable deprecated; PipeWire stack handles ALSA/Pulse/Jack)
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
    wireplumber.enable = true;
  };

  # Bluetooth
  hardware.bluetooth.enable = true;
  services.blueman.enable = true;

  # Portals for Wayland (screensharing, etc.)
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [ xdg-desktop-portal-hyprland xdg-desktop-portal-wlr xdg-desktop-portal-gtk ];
    wlr.enable = true;
    config = {
      common.default = [ "hyprland" "wlr" "gtk" ];
    };
  };

  # Fonts
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-emoji
    liberation_ttf
    dejavu_fonts
    nerd-fonts.jetbrains-mono
  ];

  # Pin system state version for stable migrations
  system.stateVersion = "25.05";
}


