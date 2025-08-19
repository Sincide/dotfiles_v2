# Dynamic Theming System - Material Design 3 with matugen
{ config, pkgs, ... }:

{
  # System-wide theming packages
  environment.systemPackages = with pkgs; [
    # Core theming tools
    matugen              # Your dynamic color generator - now in nixpkgs!
    imagemagick          # Image processing
    swww                 # Wallpaper daemon
    
    # Theme packages
    papirus-icon-theme   # Icons
    bibata-cursors       # Cursors
    
    # GTK themes
    adwaita-gtk3-theme
    
    # Font packages
    (nerdfonts.override { fonts = [ "JetBrainsMono" "FiraCode" ]; })
    noto-fonts
    noto-fonts-emoji
    liberation_ttf
    dejavu_fonts
  ];

  # GTK configuration
  programs.dconf.enable = true;
  
  # Cursor theme system-wide
  environment.variables = {
    XCURSOR_THEME = "Bibata-Modern-Classic";
    XCURSOR_SIZE = "24";
  };

  # Wallpaper directories - create structure for your categories
  systemd.tmpfiles.rules = [
    "d /home/martin/dotfiles/assets/wallpapers/space 0755 martin users -"
    "d /home/martin/dotfiles/assets/wallpapers/nature 0755 martin users -"
    "d /home/martin/dotfiles/assets/wallpapers/gaming 0755 martin users -"
    "d /home/martin/dotfiles/assets/wallpapers/minimal 0755 martin users -"
    "d /home/martin/dotfiles/assets/wallpapers/dark 0755 martin users -"
    "d /home/martin/dotfiles/assets/wallpapers/abstract 0755 martin users -"
  ];

  # Create scripts for your theming system
  environment.systemPackages = [
    (pkgs.writeScriptBin "wallpaper-manager" ''
      #!/usr/bin/env bash
      # Your wallpaper_manager.sh translated to Nix
      
      set -euo pipefail
      
      WALLPAPER_DIR="$HOME/dotfiles/assets/wallpapers"
      CONFIG_DIR="$HOME/.config"
      
      # Function to apply theme
      apply_theme() {
          local wallpaper="$1"
          
          echo "🎨 Applying theme for: $(basename "$wallpaper")"
          
          # Generate colors with matugen
          ${pkgs.matugen}/bin/matugen image "$wallpaper"
          
          # Set wallpaper with swww
          ${pkgs.swww}/bin/swww img "$wallpaper" --transition-type wipe
          
          # Restart themed applications
          systemctl --user restart waybar || true
          pkill -SIGUSR1 dunst || true
          
          echo "✨ Theme applied successfully!"
      }
      
      # Function to select wallpaper with rofi
      select_wallpaper() {
          local wallpaper
          wallpaper=$(find "$WALLPAPER_DIR" -type f \( -name "*.jpg" -o -name "*.png" \) | \
                      ${pkgs.rofi-wayland}/bin/rofi -dmenu -i -p "🖼️ Select Wallpaper")
          
          if [[ -n "$wallpaper" ]]; then
              apply_theme "$wallpaper"
          fi
      }
      
      # Function to restore last wallpaper
      restore_wallpaper() {
          local last_wallpaper="$CONFIG_DIR/swww/current_wallpaper"
          if [[ -f "$last_wallpaper" ]]; then
              apply_theme "$(cat "$last_wallpaper")"
          else
              echo "⚠️ No previous wallpaper found"
          fi
      }
      
      # Main logic
      case "''${1:-}" in
          "select")
              select_wallpaper
              ;;
          "restore")
              restore_wallpaper
              ;;
          *)
              if [[ -f "$1" ]]; then
                  apply_theme "$1"
              else
                  echo "Usage: $0 {select|restore|/path/to/wallpaper}"
                  exit 1
              fi
              ;;
      esac
    '')
    
    (pkgs.writeScriptBin "dynamic-theme-switcher" ''
      #!/usr/bin/env bash
      # Your dynamic_theme_switcher.sh translated to Nix
      
      set -euo pipefail
      
      # Theme categories mapping
      declare -A THEMES
      THEMES["space"]="Adwaita-dark"
      THEMES["nature"]="Adwaita"
      THEMES["gaming"]="Adwaita-dark"
      THEMES["minimal"]="Adwaita"
      THEMES["dark"]="Adwaita-dark"
      THEMES["abstract"]="Adwaita"
      
      detect_category() {
          local wallpaper_path="$1"
          local category
          
          for cat in "''${!THEMES[@]}"; do
              if [[ "$wallpaper_path" =~ $cat ]]; then
                  echo "$cat"
                  return
              fi
          done
          
          echo "default"
      }
      
      apply_category_theme() {
          local category="$1"
          local wallpaper="$2"
          
          echo "🎯 Detected category: $category"
          
          # Apply GTK theme based on category
          local gtk_theme="''${THEMES[$category]:-Adwaita}"
          
          # Set theme via gsettings (for GTK applications)
          ${pkgs.glib}/bin/gsettings set org.gnome.desktop.interface gtk-theme "$gtk_theme"
          ${pkgs.glib}/bin/gsettings set org.gnome.desktop.interface icon-theme "Papirus-Dark"
          ${pkgs.glib}/bin/gsettings set org.gnome.desktop.interface cursor-theme "Bibata-Modern-Classic"
          
          echo "✨ Category theme applied: $gtk_theme"
      }
      
      # Main execution
      if [[ $# -eq 2 ]]; then
          category="$1"
          wallpaper="$2"
          apply_category_theme "$category" "$wallpaper"
      elif [[ $# -eq 1 ]]; then
          wallpaper="$1"
          category=$(detect_category "$wallpaper")
          apply_category_theme "$category" "$wallpaper"
      else
          echo "Usage: $0 [category] <wallpaper_path>"
          exit 1
      fi
    '')
  ];
}