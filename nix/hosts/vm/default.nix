{ config, pkgs, lib, ... }:
{
  networking.hostName = "vm";

  users.users.martin = {
    isNormalUser = true;
    description = "Martin (VM)";
    extraGroups = [ "wheel" "networkmanager" ];
  };

  # Import VM hardware config if present
  imports = lib.optional (builtins.pathExists ./hardware-configuration.nix) ./hardware-configuration.nix;

  # VM bootloader: use GRUB (BIOS) as default
  boot.loader.grub.enable = lib.mkDefault true;
  boot.loader.grub.device = lib.mkDefault "/dev/vda"; # adjust if using different disk
}


