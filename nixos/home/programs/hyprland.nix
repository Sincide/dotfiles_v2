# Hyprland Configuration via Home Manager
{ config, pkgs, ... }:

{
  wayland.windowManager.hyprland = {
    enable = true;
    
    # Your Hyprland configuration - translated from your current setup
    settings = {
      # Monitor configuration - adjust for your setup
      monitor = [
        "DP-1,5120x1440@165,0x1440,1"      # Ultrawide center (example)
        "DP-3,2560x1440@120,2560x0,1"      # Right portrait (example)
        "HDMI-A-1,2560x1440@120,0x0,1"     # Top landscape (example)
      ];
      
      # Environment variables
      env = [
        "XCURSOR_SIZE,24"
        "XCURSOR_THEME,Bibata-Modern-Classic"
      ];
      
      # Startup applications
      exec-once = [
        "waybar"
        "waybar -c ~/.config/waybar/config-bottom -s ~/.config/waybar/style-bottom.css"
        "~/dotfiles/scripts/theming/wallpaper_manager.sh restore"
        "swww-daemon"
        "dunst"
        "hyprpolkitagent"
        "cliphist wipe"
        "wl-paste --type text --watch cliphist store"
        "wl-paste --type image --watch cliphist store"
        "hypridle"
        # CoreCtrl re-enabled with stable ppfeaturemask
        "corectrl --minimize-systray"
      ];
      
      # Input configuration
      input = {
        kb_layout = "us";
        follow_mouse = 1;
        touchpad = {
          natural_scroll = false;
        };
        sensitivity = 0;
      };
      
      # General configuration
      general = {
        gaps_in = 5;
        gaps_out = 8;
        border_size = 2;
        "col.active_border" = "rgba(33ccffee) rgba(00ff99ee) 45deg";
        "col.inactive_border" = "rgba(595959aa)";
        layout = "dwindle";
      };
      
      # Decoration
      decoration = {
        rounding = 10;
        
        blur = {
          enabled = true;
          size = 3;
          passes = 1;
          vibrancy = 0.1696;
        };
        
        drop_shadow = true;
        shadow_range = 4;
        shadow_render_power = 3;
        "col.shadow" = "rgba(1a1a1aee)";
      };
      
      # Animations
      animations = {
        enabled = true;
        
        bezier = [
          "myBezier, 0.05, 0.9, 0.1, 1.05"
        ];
        
        animation = [
          "windows, 1, 7, myBezier"
          "windowsOut, 1, 7, default, popin 80%"
          "border, 1, 10, default"
          "borderangle, 1, 8, default"
          "fade, 1, 7, default"
          "workspaces, 1, 6, default"
        ];
      };
      
      # Layout configuration
      dwindle = {
        pseudotile = true;
        preserve_split = true;
      };
      
      master = {
        new_is_master = true;
      };
      
      # Gestures
      gestures = {
        workspace_swipe = false;
      };
      
      # Miscellaneous
      misc = {
        force_default_wallpaper = 0;
        disable_hyprland_logo = true;
      };
      
      # Key bindings - your current setup
      "$mainMod" = "SUPER";
      
      bind = [
        # Basic window management
        "$mainMod, Return, exec, kitty"
        "$mainMod, Q, killactive,"
        "$mainMod, M, exit,"
        "$mainMod, E, exec, nemo"
        "$mainMod, V, togglefloating,"
        "$mainMod, D, exec, rofi -show drun"
        "$mainMod, P, pseudo,"
        "$mainMod, J, togglesplit,"
        
        # Move focus
        "$mainMod, left, movefocus, l"
        "$mainMod, right, movefocus, r"
        "$mainMod, up, movefocus, u"
        "$mainMod, down, movefocus, d"
        
        # Switch workspaces
        "$mainMod, 1, workspace, 1"
        "$mainMod, 2, workspace, 2"
        "$mainMod, 3, workspace, 3"
        "$mainMod, 4, workspace, 4"
        "$mainMod, 5, workspace, 5"
        "$mainMod, 6, workspace, 6"
        "$mainMod, 7, workspace, 7"
        "$mainMod, 8, workspace, 8"
        "$mainMod, 9, workspace, 9"
        "$mainMod, 0, workspace, 10"
        
        # Move active window to workspace
        "$mainMod SHIFT, 1, movetoworkspace, 1"
        "$mainMod SHIFT, 2, movetoworkspace, 2"
        "$mainMod SHIFT, 3, movetoworkspace, 3"
        "$mainMod SHIFT, 4, movetoworkspace, 4"
        "$mainMod SHIFT, 5, movetoworkspace, 5"
        "$mainMod SHIFT, 6, movetoworkspace, 6"
        "$mainMod SHIFT, 7, movetoworkspace, 7"
        "$mainMod SHIFT, 8, movetoworkspace, 8"
        "$mainMod SHIFT, 9, movetoworkspace, 9"
        "$mainMod SHIFT, 0, movetoworkspace, 10"
        
        # Scroll through existing workspaces
        "$mainMod, mouse_down, workspace, e+1"
        "$mainMod, mouse_up, workspace, e-1"
        
        # Screenshots
        ", Print, exec, grim -g \"$(slurp)\" - | wl-copy"
        "$mainMod, Print, exec, grim - | wl-copy"
        
        # Brightness control (your fixed ddcutil setup)
        ", XF86MonBrightnessUp, exec, ~/dotfiles/scripts/theming/rofi_brightness.sh"
        ", XF86MonBrightnessDown, exec, ~/dotfiles/scripts/theming/rofi_brightness.sh"
        
        # Audio control
        ", XF86AudioRaiseVolume, exec, pamixer -i 5"
        ", XF86AudioLowerVolume, exec, pamixer -d 5"
        ", XF86AudioMute, exec, pamixer -t"
        
        # Media control
        ", XF86AudioPlay, exec, playerctl play-pause"
        ", XF86AudioNext, exec, playerctl next"
        ", XF86AudioPrev, exec, playerctl previous"
        
        # Lock screen
        "$mainMod, L, exec, hyprlock"
        
        # Wallpaper picker - your theming system
        "$mainMod, W, exec, ~/dotfiles/scripts/theming/wallpaper_manager.sh select"
      ];
      
      # Mouse bindings
      bindm = [
        "$mainMod, mouse:272, movewindow"
        "$mainMod, mouse:273, resizewindow"
      ];
      
      # Window rules - add your specific rules here
      windowrule = [
        "float, ^(pavucontrol)$"
        "float, ^(corectrl)$"
      ];
    };
    
    # Extra configuration files can be linked here
    extraConfig = ''
      # Any additional Hyprland configuration
      # You can include your existing hyprland.conf content here
    '';
  };
  
  # Link your existing Hyprland config files
  home.file = {
    ".config/hypr/colors.conf".source = ../../config/hypr/colors.conf;
    # Add other config files as needed
  };
}