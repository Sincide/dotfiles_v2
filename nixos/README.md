# NixOS Migration Setup - August 2025

This directory contains a modern NixOS configuration with **Flakes + Home Manager** that integrates with your existing dotfiles architecture.

## 🚀 Quick Start (For Your NixOS VM)

### Step 1: Clone Your Dotfiles to NixOS VM
```bash
# In your NixOS VM
git clone /path/to/your/dotfiles ~/dotfiles
cd ~/dotfiles
```

### Step 2: Run the Installer
```bash
cd ~/dotfiles/nixos
chmod +x install.sh
./install.sh
```

## 🏗️ Architecture Overview

This setup creates a **modern NixOS system** that:
- ✅ **Uses your existing configs** from `config/`, `waybar/`, `hypr/`, etc.
- ✅ **Preserves your scripts** from `scripts/theming/`, `scripts/ai/`, etc.  
- ✅ **Translates your 397 packages** to Nix equivalents
- ✅ **Fixes your AMD GPU issues** with stable `ppfeaturemask=0x4000`
- ✅ **Enables your theming system** with `matugen` (now in nixpkgs!)

## 📁 File Structure

```
~/dotfiles/
├── nixos/                          # New NixOS configuration (this directory)
│   ├── flake.nix                  # Main flake configuration
│   ├── install.sh                 # Complete installer script  
│   ├── hosts/
│   │   ├── desktop/               # Desktop configuration
│   │   └── vm/                    # VM configuration
│   ├── modules/
│   │   ├── desktop/               # Hyprland + theming
│   │   ├── system/                # Audio, networking, etc.
│   │   └── development/           # Dev tools
│   └── home/                      # Home Manager configs
│       ├── martin.nix             # Main user config
│       └── programs/              # Program-specific configs
├── config/                        # Your existing configs (PRESERVED)
│   ├── ui/waybar/                 # Your Waybar configs
│   ├── wm/hypr/                   # Your Hyprland configs  
│   └── themes/                    # Your theming setup
├── scripts/                       # Your existing scripts (PRESERVED)
│   ├── theming/                   # Your dynamic theming scripts
│   ├── ai/                        # Your AI integration
│   └── setup/                     # Your package lists
└── assets/                        # Your wallpapers, etc. (PRESERVED)
```

## 🔄 How It Integrates Your Existing Setup

### 1. **Configuration Files**
Your existing configs are linked into the new system:
```nix
home.file = {
  ".config/hypr/hyprland.conf".source = ~/dotfiles/config/wm/hypr/hyprland.conf;
  ".config/waybar/config".source = ~/dotfiles/config/ui/waybar/config;
  ".config/waybar/style.css".source = ~/dotfiles/config/ui/waybar/style.css;
  # ... all your other configs
};
```

### 2. **Scripts Integration** 
Your scripts become Nix-managed:
```nix
home.packages = [
  (writeScriptBin "wallpaper-manager" ''
    #!/usr/bin/env bash
    # Your wallpaper_manager.sh content here, with Nix paths
  '')
  # ... all your other scripts
];
```

### 3. **Package Translation**
Your 397 packages from `scripts/setup/03-install-packages.sh` become:
```nix
home.packages = with pkgs; [
  # Essential (122 packages)
  hyprland waybar dunst rofi-wayland pipewire
  # Development (96 packages)  
  python3 nodejs rustc go neovim
  # Theming (72 packages)
  matugen imagemagick papirus-icon-theme
  # ... all your packages
];
```

## 🛠️ What the Installer Does

1. **Detects VM vs Real Hardware**
2. **Generates hardware configuration**
3. **Creates modular NixOS config structure**
4. **Integrates Home Manager with your dotfiles**
5. **Fixes AMD GPU parameters** (`ppfeaturemask=0x4000`)
6. **Installs complete system** with flakes

## 🎯 After Installation

### Your system will have:
- ✅ **NixOS 25.05** with modern flakes
- ✅ **Hyprland** with your exact configuration
- ✅ **Waybar** with dual-bar setup (top + bottom AMD monitoring)
- ✅ **Dynamic theming** with matugen + 15 app templates
- ✅ **AI integration** with Ollama + your models
- ✅ **AMD GPU control** with CoreCtrl (stable settings)
- ✅ **All your scripts** and automation
- ✅ **397 packages** translated to Nix

### Commands you'll use:
```bash
# Rebuild system
sudo nixos-rebuild switch --flake ~/dotfiles/nixos

# Update packages  
cd ~/dotfiles/nixos && nix flake update

# Home Manager only
home-manager switch --flake ~/dotfiles/nixos

# Your existing scripts (still work!)
~/dotfiles/scripts/theming/wallpaper_manager.sh select
~/dotfiles/scripts/ai/ai-health.fish
~/dotfiles/scripts/git/claude-dotfiles.fish sync
```

## 🚨 Important Notes

### **Your Existing Dotfiles Are Preserved**
- Nothing in your current `config/`, `scripts/`, `assets/` directories is changed
- The NixOS config **references** your existing files
- You can continue using your current workflow

### **Benefits Over Current Arch Setup**
- **No more system hangs** (fixed AMD GPU parameters)
- **Atomic updates** with rollback capability  
- **Reproducible system** (entire setup in Git)
- **No more AUR breakage** (matugen now in nixpkgs!)
- **Better ddcutil stability** (proper integration)

## 🔧 Customization

### To add new packages:
Edit `~/dotfiles/nixos/home/martin.nix`:
```nix
home.packages = with pkgs; [
  # Add new packages here
  your-new-package
];
```

### To modify system config:
Edit files in `~/dotfiles/nixos/modules/`

### To add new scripts:
Add them to `~/dotfiles/nixos/modules/desktop/theming.nix` or create new modules

## 🎉 Ready to Start?

In your NixOS VM:
```bash
cd ~/dotfiles/nixos
./install.sh
```

The installer will guide you through the complete setup process!