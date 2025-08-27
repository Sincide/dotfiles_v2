# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

This is a **comprehensive, production-ready Arch Linux + Hyprland dotfiles configuration** featuring:
- **Dynamic Material Design 3 theming** that adapts entire system to wallpapers
- **Dual Waybar monitoring** (top controls + bottom AMD GPU monitoring)
- **Complete system automation** with streamlined v3 installer and 25+ scripts
- **AI integration** with Ollama for automated git commits and health monitoring
- **Web-based dashboard** for real-time system oversight
- **Zero-intervention setup** from fresh Arch installation to complete desktop
- **Advanced GPU control** with CoreCtrl polkit automation and monitoring
- **Desktop brightness control** for external monitors via ddcutil integration

This represents one of the most sophisticated dotfiles automation systems available, with enterprise-level logging, error handling, and user experience optimization.

---

## Current System Architecture (August 2025)

### **Core Desktop Environment**

**Window Manager & Compositor:**
- **Hyprland**: Wayland compositor with 10+ modular config files in `hypr/conf/`
- **Waybar**: Sophisticated dual-bar system with real-time monitoring
  - **Top Bar**: Application launcher, workspaces, window titles, system controls, brightness control
  - **Bottom Bar**: Claude AI monitoring, AMD GPU stats (temp, fan, usage, VRAM, power), system resources
- **Dynamic Theming**: Matugen-powered Material Design 3 system with 15 application templates
- **AI Integration**: Ollama with 14+ specialized models for various tasks
- **GPU Management**: CoreCtrl with automated polkit permissions for AMD RX 7900 XT

**Key Architecture Components:**
- `scripts/install-v3/`: Modern modular installer with 14 phases
- `scripts/brightness/`: Desktop monitor brightness control via ddcutil
- `scripts/theming/`: Dynamic wallpaper-based Material Design 3 theming
- `scripts/ai/`: Claude usage monitoring and AI health diagnostics
- `config/`: Unified configuration structure for all desktop components
- `matugen/`: Dynamic theming engine affecting 15+ applications simultaneously

### **Installation System (V3)**

**Modern Installer Architecture:**
The repository now uses a streamlined **v3 installer** (`install-v3.sh`) that replaces the old fragmented setup:

```
install-v3.sh → scripts/install-v3/
├── 01_prerequisites.sh      # System validation and yay setup
├── 02_chaotic_aur.sh        # Fast AUR package access
├── 03_packages.sh           # Curated package installation
├── 04_deploy_dotfiles.sh    # Intelligent symlink deployment
├── 05_theming.sh            # Material Design 3 setup
├── 06_user_groups.sh        # User permissions configuration
├── 07_services.sh           # System services + CoreCtrl polkit
├── 08_ai.sh                 # Ollama AI platform setup
├── 09_virtualization.sh     # VM and container setup
├── 10_storage.sh            # Storage and backup configuration
├── 11_user_setup.sh         # Shell and environment finalization
├── 12_claude_code.sh        # Claude Code CLI integration
├── 13_deploy_scripts.sh     # Script deployment and permissions
└── 14_dashboard.sh          # Web dashboard setup
```

**Package Categories:**
- **Core**: Essential system packages (Hyprland, audio, fonts, tools)
- **Development**: Programming tools (Python, Node, Rust, Go, editors including Zed)
- **Gaming**: Steam, wine, AMD GPU drivers (vulkan-radeon, lib32-vulkan-radeon)
- **Theming**: Visual customization tools and themes
- **Media**: Video/audio players and codecs
- **Optional**: Communication and utility applications

### **Advanced Features**

**GPU Management & Monitoring:**
- **AMD RX 7900 XT Integration**: Comprehensive monitoring via bottom Waybar
- **CoreCtrl Automation**: Automatic polkit rule creation for GPU control
- **Real-time Metrics**: Temperature, fan speed, power draw, VRAM usage
- **Visual Indicators**: Dynamic icons based on performance thresholds
- **Hardware Integration**: Direct sensor reading from `/sys/class/drm/`

**AI-Powered Workflows:**
- **Claude Usage Monitoring**: Real-time token usage tracking in Waybar
- **AI Health Diagnostics**: Comprehensive system health checking with AI models
- **Automated Git Workflows**: AI-generated commit messages with fallback systems
- **Model Management**: 14+ specialized Ollama models for different tasks

**Dynamic Theming System:**
- **Material Design 3**: Wallpaper-triggered system-wide color coordination
- **15+ Application Support**: Hyprland, Waybar, GTK, Kitty, Dunst, and more
- **Template Architecture**: Matugen-powered dynamic color generation
- **Category-Based Themes**: Space, nature, gaming, minimal theme detection

**Desktop Control Systems:**
- **External Monitor Brightness**: ddcutil-based control with rofi selector
- **System Tray Integration**: Comprehensive system tray with all controls
- **Multi-Monitor Support**: Complex 3-display configurations
- **Performance Optimization**: OLED-friendly dark themes and battery optimization

---

## Development Commands & Workflows

### **Essential Development Commands**

**System Monitoring & Diagnostics:**
```bash
# Web Dashboard (comprehensive monitoring)
dashboard                               # Launch web interface (port 8080)

# AI & System Health
scripts/ai/ai-health.fish              # Comprehensive diagnostics
scripts/ai/ai-health.fish gpu          # GPU-specific health check
scripts/ai/ai-health.fish models       # AI model management

# GPU Monitoring
scripts/theming/test_amdgpu_sensors.sh  # AMD GPU sensor validation
```

**Theme Development & Management:**
```bash
# Dynamic Theming System
scripts/theming/wallpaper_manager.sh           # Interactive wallpaper selection
scripts/theming/wallpaper_manager.sh select    # Rofi-based wallpaper picker
matugen image /path/to/wallpaper.jpg           # Generate Material Design 3 colors
scripts/theming/dynamic_theme_switcher.sh      # Apply category-based themes
scripts/theming/restart_cursor_apps.sh         # Restart all themed applications
```

**Installation & System Management:**
```bash
# V3 Installer (primary installation method)
./install-v3.sh                        # Complete system installation
./install-v3.sh --minimal              # Minimal installation
./install-v3.sh --resume               # Resume from last failed phase

# Individual Module Execution
bash scripts/install-v3/modules/07_services.sh     # CoreCtrl polkit setup
bash scripts/install-v3/modules/03_packages.sh     # Package installation only
```

**AI-Powered Git Workflow:**
```bash
# AI-Powered Git Management
scripts/git/claude-dotfiles.fish sync                    # Smart sync with AI commits
scripts/git/claude-dotfiles.fish                         # Interactive git menu
scripts/git/claude-dotfiles.fish claude-test             # Test AI commit generation
```

### **Brightness Control System:**
```bash
# External Monitor Brightness (desktop-only)
scripts/brightness/rofi-brightness.sh selector    # Open brightness selector
scripts/brightness/rofi-brightness.sh set 75      # Set specific brightness
scripts/brightness/rofi-brightness.sh status      # Get current status for waybar
```

---

## Development Rules & Best Practices

### **🔧 Active Development Guidelines (When Building/Coding)**

**IMPORTANT**: When actively developing quickshell components or other system features, Claude must:

1. **Explain All Commands**: Every bash command, QML code block, or system modification must be preceded by a clear explanation of:
   - What the command does
   - Why it's necessary 
   - What the expected outcome is
   - Any potential risks or side effects

2. **Step-by-Step Development**: Break complex tasks into clear, sequential steps with explanations

3. **Code Documentation**: Provide inline comments for complex QML/configuration code

4. **Verification Steps**: After each major change, explain how to verify it worked correctly

5. **Fallback Planning**: Always mention how to revert changes if something goes wrong

**Example Format:**
```bash
# I'm going to create the quickshell configuration directory
# This command creates the nested directory structure needed for quickshell components
mkdir -p ~/.config/quickshell/{components,themes,scripts}

# Now I'll create the main shell configuration file
# This QML file will serve as the entry point for our quickshell setup
```

### **General Development Philosophy**

**When working with this codebase:**
1. **Follow the modular patterns** - each component has a specific purpose
2. **Use the v3 installer** - modern, phase-based installation system
3. **Leverage AI integration** - use `claude-dotfiles.fish sync` for commits  
4. **Test with dry-run modes** - validate before applying changes
5. **Monitor via dashboard** - use web interface for system oversight
6. **Respect the template system** - maintain Material Design 3 consistency
7. **Document changes** - update comments and this CLAUDE.md file
8. **Test across the automation pipeline** - verify theming, monitoring, and services

### **Code Standards & Conventions**

**Configuration Management:**
- Use the established logging system with timestamp patterns
- Maintain modular configuration structure
- Follow existing naming conventions
- Test changes with dry-run modes where available

**QML/Quickshell Development:**
- Use proper import statements (`import Quickshell`, `import QtQuick`)
- Follow Material Design 3 theming patterns
- Implement proper error handling and fallbacks
- Document component interfaces and dependencies

**Script Development:**
- Follow bash scripting best practices with error handling
- Use the established logging functions
- Implement dry-run capabilities where appropriate
- Test on actual hardware (AMD RX 7900 XT, external monitors)

---

## Advanced System Components

### **Quickshell Migration Planning**

**Status**: Planning phase complete with viable QML implementations
**Next Phase**: Active development and implementation

The repository includes `QUICKSHELL-MIGRATION-PLAN.md` with comprehensive migration strategy from Waybar + Dunst + Rofi to unified Quickshell system featuring:
- **Status bar consolidation** with real QML examples
- **Notification system** replacement with history panel
- **Application launcher** with search and categorization
- **Control center** implementation (new capability)
- **Advanced Wayland integration** with Hyprland-specific features

### **GPU Management Excellence**

**AMD RX 7900 XT Integration:**
- Comprehensive real-time monitoring via bottom Waybar
- CoreCtrl with automated polkit permissions (no manual setup required)
- ddcutil-based external monitor brightness control
- Visual performance indicators with dynamic thresholds
- Hardware-specific optimizations and sensor integration

### **AI Ecosystem Integration**

**Local LLM Infrastructure:**
- 14+ specialized Ollama models for different tasks
- Real-time Claude usage monitoring with token tracking
- AI-powered git commit generation with intelligent fallbacks
- System health diagnostics with AI-enhanced analysis
- ROCm GPU acceleration for local AI inference

---

## Repository Structure & Key Files

### **Configuration Architecture**
```
~/dotfiles/
├── install-v3.sh                    # Modern installer entry point
├── QUICKSHELL-MIGRATION-PLAN.md     # Comprehensive migration strategy
├── scripts/install-v3/              # Modular installer system
│   └── modules/                     # 14 installation phases
├── scripts/brightness/              # External monitor brightness control
├── scripts/ai/                      # AI integration and monitoring
├── scripts/theming/                 # Dynamic Material Design 3 theming
├── config/                          # Unified configuration structure
│   ├── wm/hypr/                    # Hyprland modular configuration
│   ├── ui/waybar/                  # Dual-bar system configuration
│   └── themes/matugen/             # Dynamic theming templates
├── dashboard/                       # Python web monitoring interface
└── logs/                           # Centralized logging system
```

### **Key Executables & Entry Points**
- `./install-v3.sh` - Primary installation system
- `dashboard` (fish function) - Web monitoring interface
- `scripts/theming/wallpaper_manager.sh` - Dynamic theming system
- `scripts/git/claude-dotfiles.fish` - AI-powered git workflows
- `scripts/ai/ai-health.fish` - Comprehensive system diagnostics

---

## Current Development Focus

### **Active Projects (August 2025)**
1. **Quickshell Migration**: Complete desktop shell consolidation
2. **AI Integration Enhancement**: Advanced Claude monitoring and workflow automation
3. **GPU Management Optimization**: Enhanced AMD RX 7900 XT control and monitoring
4. **Material Design 3 Evolution**: Expanded theming system coverage

### **System Maturity Level**
- **Installation**: Production-ready v3 installer with comprehensive automation
- **Configuration**: Enterprise-level modular configuration management  
- **Monitoring**: Advanced real-time system oversight via web dashboard
- **Theming**: Sophisticated wallpaper-triggered Material Design 3 coordination
- **AI Integration**: Local LLM automation with intelligent fallback systems

This dotfiles repository represents **enterprise-level Linux desktop automation** suitable for power users, developers, and system administrators who require both aesthetic excellence and operational reliability. The system demonstrates technical sophistication while maintaining user-friendly automation and comprehensive documentation.

---

## Important Notes for Claude

### **Package Management Rule**
- **User handles all package installations** - Claude should never attempt `yay`, `pacman`, or `pip install` commands
- Packages should be added to the v3 installer modules for future installations
- Suggest installation commands but let the user execute them

### **Hardware-Specific Considerations**
- System is **desktop-only** (no laptop display support in brightness scripts)
- **AMD RX 7900 XT** GPU with specific sensor paths and control methods
- **External monitors** controlled via ddcutil (requires i2c permissions)
- **Multi-monitor setup** with complex workspace management

### **Development Environment**
- **Arch Linux** with bleeding-edge packages and AUR integration
- **Wayland-native** with Hyprland compositor
- **ROCm acceleration** for AI workloads
- **Material Design 3** theming system integration
- **Enterprise logging** with timestamped, searchable logs

This comprehensive system requires careful attention to modular patterns, proper testing, and respect for the sophisticated automation already in place.