{ config, pkgs, lib, ... }:
{
  # Replace with your hostname
  networking.hostName = "main";

  # Users
  users.users.martin = {
    isNormalUser = true;
    description = "Martin";
    extraGroups = [ "wheel" "networkmanager" ];
  };

  # Import the system's hardware configuration directly
  imports = [ /etc/nixos/hardware-configuration.nix ];

  # Required for bootable system; user must set target disk/EFI config here post-install
  boot.loader.systemd-boot.enable = lib.mkDefault true;
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;
}


