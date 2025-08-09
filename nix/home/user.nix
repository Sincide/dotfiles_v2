{ config, pkgs, lib, userName ? "martin", ... }:
let
  dotfiles = "${config.home.homeDirectory}/dotfiles";
in
{
  home.username = userName;
  home.homeDirectory = "/home/${userName}";
  # Required by Home Manager; choose the release you're targeting
  home.stateVersion = "25.05";
  programs.home-manager.enable = true;

  # User packages (duplicates with system for convenience; harmless)
  home.packages = with pkgs; [
    swww matugen
    waybar dunst rofi-wayland
    kitty fish tmux neovim
    ripgrep fd fzf eza bat jq
    cliphist
  ];

  # Link existing configs from repo into ~/.config (templates untouched)
  xdg.enable = true;
  xdg.configFile = {
    "hypr".source = dotfiles + "/config/wm/hypr";
    "niri".source = dotfiles + "/config/wm/niri";
    "waybar".source = dotfiles + "/config/ui/waybar";
    "kitty".source = dotfiles + "/config/editors/kitty";
    "fish".source = dotfiles + "/config/shell/fish";
    "dunst".source = dotfiles + "/config/ui/dunst";
    "rofi".source = dotfiles + "/config/ui/rofi";
    "swappy".source = dotfiles + "/config/ui/swappy";
    "matugen".source = dotfiles + "/config/themes/matugen";
    "gtk-3.0".source = dotfiles + "/config/themes/gtk/gtk-3.0";
    "gtk-4.0".source = dotfiles + "/config/themes/gtk/gtk-4.0";
  };

  # systemd --user services for session components
  systemd.user.services = {
    "swww-daemon" = {
      Unit = { Description = "swww daemon"; After = [ "graphical-session.target" ]; }; 
      Service = { ExecStart = "${pkgs.swww}/bin/swww-daemon"; Restart = "on-failure"; RestartSec = 2; }; 
      Install = { WantedBy = [ "graphical-session.target" ]; };
    };

    "wallpaper-restore" = {
      Unit = { Description = "Restore wallpaper via wallpaper_manager.sh"; After = [ "swww-daemon.service" ]; };
      Service = { ExecStart = "${config.home.homeDirectory}/dotfiles/scripts/theming/wallpaper_manager.sh restore"; }; 
      Install = { WantedBy = [ "graphical-session.target" ]; };
    };

    "waybar-top" = {
      Unit = { Description = "Waybar top"; After = [ "graphical-session.target" "swww-daemon.service" ]; };
      Service = { ExecStart = "${pkgs.waybar}/bin/waybar"; Restart = "on-failure"; RestartSec = 2; };
      Install = { WantedBy = [ "graphical-session.target" ]; };
    };

    "waybar-bottom" = {
      Unit = { Description = "Waybar bottom"; After = [ "graphical-session.target" "swww-daemon.service" ]; };
      Service = { ExecStart = ''${pkgs.waybar}/bin/waybar -c "${config.home.homeDirectory}/.config/waybar/config-bottom" -s "${config.home.homeDirectory}/.config/waybar/style-bottom.css"''; Restart = "on-failure"; RestartSec = 2; };
      Install = { WantedBy = [ "graphical-session.target" ]; };
    };

    "waybar-left" = {
      Unit = { Description = "Waybar left"; After = [ "graphical-session.target" "swww-daemon.service" ]; };
      Service = { ExecStart = ''${pkgs.waybar}/bin/waybar -c "${config.home.homeDirectory}/.config/waybar/config-left" -s "${config.home.homeDirectory}/.config/waybar/style-left.css"''; Restart = "on-failure"; RestartSec = 2; };
      Install = { WantedBy = [ "graphical-session.target" ]; };
    };

    dunst = {
      Unit = { Description = "Dunst"; After = [ "graphical-session.target" ]; };
      Service = { ExecStart = "${pkgs.dunst}/bin/dunst"; Restart = "on-failure"; RestartSec = 2; };
      Install = { WantedBy = [ "graphical-session.target" ]; };
    };
  };
}


