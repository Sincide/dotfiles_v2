{ config, pkgs, lib, ... }:
{
  networking.hostName = "vm";

  users.users.martin = {
    isNormalUser = true;
    description = "Martin (VM)";
    extraGroups = [ "wheel" "networkmanager" ];
  };

  # VM friendly tweaks can be added here later
  # imports = [ ./hardware-configuration.nix ];
}


