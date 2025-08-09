{ config, pkgs, lib, ... }:
{
  # Gaming defaults enabled
  programs.steam.enable = true;
  programs.gamemode.enable = true;

  environment.systemPackages = with pkgs; [
    mangohud
    wineWowPackages.full
    winetricks
    vkd3d
    corectrl
    radeontop
    vulkan-tools
    mesa-demos
    ddcutil
  ];
}


