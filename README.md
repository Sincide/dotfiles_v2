# 🌌 Evil Space Dotfiles - Refactored & Organized

**Transform your Arch Linux into a beautiful, intelligent desktop experience with improved maintainability**

A complete Hyprland + Material Design 3 setup with dynamic theming, real-time GPU monitoring, and AI integration. Now with a **clean, modular structure** that makes customization and maintenance effortless.

![Desktop Preview](assets/screenshots/desktop-preview.png)

## 🎯 What's New in This Refactor

### 📁 **Organized Structure**
- **Modular configuration** - All configs organized by purpose in `config/`
- **Clear separation** - Apps, scripts, assets, and docs in dedicated directories
- **Better maintainability** - Easy to find, modify, and extend configurations
- **Preserved functionality** - Everything works exactly as before

### 🔄 **Improved Installation**
- **Single entry point** - `./install.sh` handles all installation scenarios
- **Interactive installer** - Choose quick start, full install, or custom components
- **Better error handling** - Comprehensive logging and status tracking
- **Update mechanism** - Easy updates for existing installations

## ✨ What You Get

🎨 **Dynamic Theming** - Colors change instantly based on your wallpaper  
📊 **Dual Status Bars** - Clean controls + comprehensive AMD GPU monitoring  
🤖 **AI Integration** - Local AI models with Ollama  
🌌 **Space Theme** - Beautiful cosmic aesthetic with glassmorphism effects  
⚡ **High Performance** - Optimized for AMD GPUs with real-time monitoring  
🚀 **One-Click Setup** - Complete installation in 45-90 minutes  

## 🚀 Quick Start

### Prerequisites
- Fresh Arch Linux installation
- Internet connection  
- AMD GPU (recommended for full monitoring features)

### Installation

**⚠️ Important**: Clone to `dotfiles` directory (without v2) for correct path resolution:

```bash
git clone https://gitlab.com/marerm/dotfiles_v2.git dotfiles
cd dotfiles
./install.sh
```

**Why this matters**: All scripts and configurations expect the directory to be named `dotfiles`. Even though the repository is called `dotfiles_v2`, cloning it to `dotfiles` ensures all path references work correctly.

**Alternative methods** (if you prefer):
```bash
# Clone and rename
git clone https://gitlab.com/marerm/dotfiles_v2.git dotfiles_v2
mv dotfiles_v2 dotfiles

# Or clone and symlink
git clone https://gitlab.com/marerm/dotfiles_v2.git dotfiles_v2
ln -s dotfiles_v2 dotfiles
```

The **interactive installer** will guide you through:
- **🚀 Quick Start**: Essential setup in 15-30 minutes
- **🌟 Full Install**: Complete environment in 45-90 minutes  
- **🔧 Custom Install**: Pick and choose components
- **📖 Documentation**: Learn about the new structure
- **🔄 Updates**: Easy updates for existing installations

## 📁 New Directory Structure

```
dotfiles/
├── config/                    # All configuration files organized by purpose
│   ├── shell/                 # Shell configurations
│   │   └── fish/              # Fish shell config and functions
│   ├── editors/               # Text editors
│   │   └── nvim/              # Neovim configuration
│   ├── terminals/             # Terminal emulators
│   │   └── alacritty/         # Alacritty configuration (dynamic MD3 + screensaver)
│   ├── ui/                    # User interface components
│   │   ├── waybar/            # Status bar configuration
│   │   ├── dunst/             # Notification daemon
│   │   ├── rofi/              # Application launcher
│   │   └── swappy/            # Screenshot editor
│   ├── themes/                # Theming system
│   │   ├── matugen/           # Material Design 3 color generation
│   │   ├── gtk/               # GTK 3/4 theming
│   │   └── assets/            # Theme assets and cached themes
│   └── wm/                    # Window managers
│       ├── hypr/              # Hyprland configuration
│       └── niri/              # Niri configuration
├── apps/                      # Application-specific configurations
│   ├── qbittorrent/           # BitTorrent client config
│   └── dashboard/             # System monitoring dashboard
├── scripts/                   # All automation scripts
│   ├── setup/                 # Installation and setup scripts
│   ├── theming/               # Theme management scripts
│   ├── ai/                    # AI integration tools
│   ├── git/                   # Git automation with AI
│   ├── media/                 # Media organization tools
│   ├── cleanup/               # System cleanup utilities
│   └── tui/                   # Terminal UI applications
├── assets/                    # Static resources
│   └── wallpapers/            # Categorized wallpapers
│       ├── space/             # Space-themed wallpapers
│       ├── nature/            # Nature-themed wallpapers
│       ├── gaming/            # Gaming-themed wallpapers
│       ├── minimal/           # Minimal wallpapers
│       └── abstract/          # Abstract wallpapers
├── docs/                      # Documentation
│   ├── ARCHITECTURE.md        # System architecture
│   ├── DYNAMIC_THEMES.md      # Theming system docs
│   └── planning/              # Development planning
├── install.sh                 # Bootstrap installation script
└── README.md                  # This file
```

## 🔧 Configuration Organization

### 🐚 **Shell Configuration** (`config/shell/fish/`)
- **config.fish** - Main shell configuration with aliases and functions
- **theme-dynamic.fish** - Dynamic theme integration for shell
- **functions/** - Custom Fish functions

### ✏️ **Editor Configuration** (`config/editors/`)
- **nvim/** - Complete Neovim setup with plugins and LSP

### ⌨️ **Terminal Configuration** (`config/terminals/`)
- **alacritty/** - Fast, GPU-accelerated terminal with dynamic MD3 theming and screensaver

### 🎨 **UI Configuration** (`config/ui/`)
- **waybar/** - Top and bottom status bars with GPU monitoring
- **dunst/** - Notification styling and behavior
- **rofi/** - Application launcher theming
- **swappy/** - Screenshot annotation tool

### 🌈 **Theme System** (`config/themes/`)
- **matugen/** - Material Design 3 color generation and templates
- **gtk/** - GTK 3/4 application theming
- **assets/** - Theme files and cached configurations

### 🪟 **Window Manager** (`config/wm/hypr/`)
- **hyprland.conf** - Main Hyprland configuration
- **conf/** - Modular configuration files (keybinds, rules, etc.)

## 🚀 Installation Options

### 1. 🚀 Quick Start (15-30 minutes)
Essential components for immediate use:
- Prerequisites and system setup
- Core package installation (minimal)
- Dotfiles deployment
- Basic theming setup

### 2. 🌟 Full Install (45-90 minutes)
Complete Evil Space environment:
- All system components
- AI integration with Ollama
- Dashboard and monitoring
- Complete theming system
- Media management tools

### 3. 🔧 Custom Install
Choose specific components:
- Prerequisites & System Setup
- Package Installation
- Dotfiles Deployment
- Theming System
- AI Integration
- Dashboard & Monitoring
- Media & Storage Setup

## 🎛️ Usage After Installation

### Change Wallpaper and Theme
```bash
# Use the wallpaper manager (includes theme switching)
theme

# Or use the keybind
Super + W
```

### Start the Dashboard
```bash
# Start the monitoring dashboard
fish ~/dotfiles/apps/dashboard/start_dashboard.fish

# Access at http://localhost:8080
```

### AI Integration
```bash
# Check AI system health
ai

# Use AI for git commits
dots

# Quick AI queries
ai-quick
```

### Screensaver System
```bash
# Manual screensaver control
screensaver      # Launch screensaver on all monitors
screensaver-kill # Kill all screensaver instances

# Automatic via hypridle (configured):
# - 2.5min idle: Launches screensaver
# - Mouse/keyboard: Instantly dismisses screensaver  
# - 5min idle: Locks screen and kills screensaver
```

### Shell Aliases
```bash
# Git with AI
dots         # Smart sync with AI commit messages
dotps        # Pull and sync
dotst        # Status check
dotd         # Show diff

# AI shortcuts
ai           # AI health check
ai-quick     # Quick AI queries
ai-gpu       # GPU-specific AI analysis
ai-models    # List available models

# Theming
theme        # Launch theme switcher
wall         # Set wallpaper directly
```

## 🔄 Migration from Old Structure

If you're upgrading from the old structure, the installer will:

1. **Backup existing configurations** automatically
2. **Migrate to new structure** with proper symlinking
3. **Update all references** in configuration files
4. **Maintain full functionality** with zero breaking changes

### Key Changes Made:
- **Moved configurations** from root to `config/` subdirectories
- **Updated template paths** in Matugen configuration
- **Modified source paths** in Hyprland configuration
- **Updated deployment scripts** to handle new structure
- **Enhanced dashboard** to detect new location
- **Improved bootstrap** with interactive installer

## 🛠️ What's Included

### Core Applications
| Category | Count | Examples |
|----------|-------|----------|
| **Essential** | 89 | System tools, drivers, basics |
| **Development** | 67 | VS Code, Git, programming tools |
| **Multimedia** | 45 | OBS, GIMP, audio/video tools |
| **Gaming** | 23 | Steam, Lutris, compatibility |
| **Theming** | 18 | Icons, cursors, GTK themes |
| **Optional** | 15 | Extra utilities and tools |

### Key Components
- **Hyprland** - Wayland compositor
- **Waybar** - Status bars with monitoring
- **Rofi** - Application launcher
- **Alacritty** - GPU-accelerated terminal
- **Fish Shell** - Smart command line
- **Matugen** - Material Design 3 colors
- **Ollama** - Local AI platform
- **Dunst** - Smart notifications
- **Terminal Screensaver** - Multi-monitor animated screensaver with mouse dismissal

## 📚 Documentation

- **[System Architecture](docs/ARCHITECTURE.md)** - Complete technical overview
- **[Dynamic Themes](docs/DYNAMIC_THEMES.md)** - Theming system documentation
- **[Planning](docs/planning/)** - Development planning and roadmap

## 🌡️ GPU Monitoring

### Supported Hardware
- **AMD RX 7000 Series** - Full monitoring (temp, fan, usage, VRAM, power)
- **AMD RX 6000 Series** - Complete monitoring support
- **AMD RX 5000 Series** - Temperature, fan, and usage monitoring
- **Other AMD GPUs** - Basic monitoring available

### Visual Indicators
- **Temperature**: ❄️ Cool → 🌡️ Normal → 🔥 Warning → 💀 Critical
- **Fan Speed**: 😴 Idle → 🌬️ Low → 💨 Medium → 🌪️ High  
- **GPU Usage**: 💤 Low → 🔋 Medium → ⚡ High → 🚀 Maximum
- **VRAM**: 🟢 Plenty → 🟡 Medium → 🟠 High → 🔴 Critical

## 🤖 AI Integration

### Local AI Processing
- **Privacy-First**: All AI processing happens locally
- **No External Calls**: Zero data transmission to external servers
- **Model Selection**: Choose from 14+ specialized models

### AI-Powered Features
- **Git Automation**: Intelligent commit message generation
- **Log Analysis**: Real-time system log analysis
- **System Health**: Performance monitoring and recommendations
- **Chat Interface**: TUI-based AI assistant

## 💡 Tips and Tricks

### Keyboard Shortcuts
- `Super + Return` - Open terminal (Alacritty)
- `Super + D` - Application launcher (Rofi)
- `Super + W` - Wallpaper manager
- `Super + Q` - Close window
- `Super + F` - Toggle fullscreen

### Customization
- **Wallpapers**: Add to `assets/wallpapers/` in appropriate category
- **Themes**: Modify templates in `config/themes/matugen/templates/`
- **Scripts**: Add custom scripts to `scripts/` subdirectories
- **Apps**: Add app configs to `apps/` directory

### Maintenance
- **Update installation**: `./install.sh` → Option 5
- **View logs**: Check `logs/` directory
- **Backup configs**: Automatic backups in `~/.config/dotfiles-backups/`

## 🔧 Troubleshooting

### Common Issues
1. **Symlinks not working**: Run `./install.sh` → Option 3 → Dotfiles Deployment
2. **Themes not applying**: Check `config/themes/matugen/config.toml` paths
3. **Dashboard not starting**: Verify Python and dependencies
4. **AI not working**: Check Ollama installation and models

### Support
- **Check logs**: `logs/` directory contains detailed installation logs
- **Read documentation**: `docs/` directory has comprehensive guides
- **Use AI assistant**: `ai` command for system analysis

## 🎉 Credits

This refactored structure improves upon the original Evil Space dotfiles while maintaining full functionality and adding better organization for long-term maintainability.

**Original Features + New Organization = Better Experience**

---

*Enjoy your beautifully organized Evil Space desktop! 🌌*
