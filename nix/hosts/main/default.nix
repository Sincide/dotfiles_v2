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

  # Import hardware config from the repo (copied here by nix/bootstrap.sh).
  # Avoid importing /etc paths from a flake (pure eval forbids absolute /etc).
  imports = lib.optional (builtins.pathExists ./hardware-configuration.nix) ./hardware-configuration.nix;

  # Required for bootable system; user must set target disk/EFI config here post-install
  boot.loader.systemd-boot.enable = lib.mkDefault true;
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;
}


