# Fedora Hyprland Setup - Modular Installation System

This directory contains a comprehensive, modular setup system for installing and configuring a complete Hyprland desktop environment on Fedora Linux.

## Overview

The modular approach replaces the monolithic `fedora-post-install.sh` script with individual, focused scripts that handle specific aspects of the installation. This provides better error handling, easier maintenance, and more flexibility.

## Architecture

### Main Orchestration Script
- **`00-fedora-main.sh`** - Main script that coordinates the entire installation process

### Phase 1: Prerequisites & Repository Setup
- **`01-fedora-prerequisites.sh`** - System requirements verification
- **`02-fedora-repositories.sh`** - RPM Fusion, COPR, and Flathub setup

### Phase 2: Package Installation
- **`03-fedora-essential-packages.sh`** - Core system packages (Hyprland, audio, fonts)
- **`04-fedora-development-packages.sh`** - Programming languages and dev tools
- **`05-fedora-theming-packages.sh`** - GTK themes, icons, fonts
- **`06-fedora-multimedia-packages.sh`** - Media players and codecs
- **`07-fedora-gaming-packages.sh`** - Gaming platforms and tools
- **`08-fedora-optional-packages.sh`** - Optional applications
- **`09-fedora-copr-packages.sh`** - COPR-specific packages (Hyprland ecosystem)
- **`10-fedora-flatpak-apps.sh`** - Flatpak applications from Flathub

### Phase 3: Configuration & Dotfiles
- **`11-fedora-deploy-dotfiles.sh`** - Deploy configuration files
- **`12-fedora-setup-theming.sh`** - Dynamic theming system setup

### Phase 4: Services & System Setup
- **`13-fedora-setup-services.sh`** - System and user service configuration
- **`14-fedora-user-groups.sh`** - User group memberships
- **`15-fedora-shell-setup.sh`** - Fish shell configuration

### Phase 5: Final Setup & Optimization
- **`16-fedora-ollama-setup.sh`** - AI platform (Ollama) setup
- **`17-fedora-manual-installs.sh`** - Manual installations (zellij, etc.)
- **`18-fedora-system-optimization.sh`** - Performance optimizations

## Usage

### Quick Start
```bash
# Full interactive installation
./scripts/fedora-setup/00-fedora-main.sh

# Automated full installation
./scripts/fedora-setup/00-fedora-main.sh --yes

# Minimal installation (essential packages only)
./scripts/fedora-setup/00-fedora-main.sh --minimal

# Dry run (preview what would be done)
./scripts/fedora-setup/00-fedora-main.sh --dry-run
```

### Individual Script Usage
Each script can be run independently:
```bash
# Run prerequisites check
./scripts/fedora-setup/01-fedora-prerequisites.sh

# Setup repositories only
./scripts/fedora-setup/02-fedora-repositories.sh --yes

# Install only development packages
./scripts/fedora-setup/04-fedora-development-packages.sh
```

### Common Options
All scripts support these options:
- `--dry-run` - Show what would be done without making changes
- `--yes` - Skip confirmation prompts
- `--help` - Show detailed help information

## Features

### Robust Error Handling
- Individual package installation with fallback
- Graceful handling of missing repositories
- Comprehensive logging with timestamps
- Color-coded output for easy status identification

### Modular Design
- Each script focuses on a specific task
- Can be run independently or as part of the full installation
- Easy to customize by editing individual scripts
- Supports partial installations

### Repository Management
- Automatic RPM Fusion setup (Free and Non-Free)
- COPR repository management for Hyprland ecosystem
- Flathub configuration for Flatpak applications  
- Fallback mechanisms for unavailable repositories

### Package Categories
- **Essential**: ~70 packages (Hyprland, audio, fonts, core tools)
- **Development**: ~25 packages (languages, IDEs, containers)
- **Theming**: ~20 packages (themes, icons, fonts)
- **Multimedia**: ~15 packages (players, codecs)
- **Gaming**: ~12 packages (Steam, Wine, tools)
- **Optional**: ~12 packages (communication, utilities)
- **COPR**: ~15 packages (advanced Hyprland tools)
- **Flatpak**: ~5 applications (Discord, Signal, etc.)

### Advanced Features
- Dynamic Material Design 3 theming system
- AI integration with Ollama
- Fish shell with custom functions
- Service management automation
- User group configuration
- System performance optimizations

## Logging

All scripts create detailed logs in `~/dotfiles/logs/` with timestamps:
- `fedora-main-setup_YYYYMMDD_HHMMSS.log` - Main installation log
- `fedora-prerequisites_YYYYMMDD_HHMMSS.log` - Prerequisites check
- `fedora-essential-packages_YYYYMMDD_HHMMSS.log` - Package installation
- And individual logs for each component

## Customization

### Editing Package Lists
Each package installation script contains easily editable package arrays:
```bash
# In 04-fedora-development-packages.sh
get_development_packages() {
    local packages=(
        "python3"      # Keep this
        "nodejs"       # Keep this  
        # "rust"       # Comment out to skip
        "golang"       # Add new packages
    )
    printf '%s\n' "${packages[@]}"
}
```

### Adding New Scripts
1. Create new script following naming convention: `NN-fedora-description.sh`
2. Use existing scripts as templates for consistent structure
3. Add to main script's phase execution
4. Make executable: `chmod +x NN-fedora-description.sh`

### Repository Configuration
Edit `02-fedora-repositories.sh` to:
- Add new COPR repositories
- Configure additional package sources
- Modify repository priorities

## Troubleshooting

### Common Issues
1. **COPR packages fail**: Normal for some Fedora versions - fallbacks are in place
2. **Flatpak not available**: Run repository setup first
3. **Permission errors**: Ensure user is in `wheel` group
4. **Network timeouts**: Check internet connection and try again

### COPR Repository Issues
If COPR packages installation fails, use the dedicated test and fix script:

```bash
# Test COPR repository status
./test-copr-setup.sh --verbose

# Test and automatically fix COPR issues
./test-copr-setup.sh --fix --verbose

# Check specific COPR availability
sudo dnf copr search hyprland
sudo dnf copr search eza
```

### Debug Mode
Run any script with verbose output:
```bash
bash -x ./scripts/fedora-setup/01-fedora-prerequisites.sh
# Or use the built-in debug flag
./00-fedora-main.sh --debug
```

### Log Analysis
Check detailed logs for troubleshooting:
```bash
tail -f ~/dotfiles/logs/fedora-main-setup_*.log
```

## Compatibility

### Supported Fedora Versions
- **Fedora 39**: Fully supported
- **Fedora 40**: Fully supported  
- **Fedora 41**: Fully supported
- **Fedora 42+**: Some COPR packages may be unavailable

### Hardware Requirements
- **RAM**: 4GB minimum, 8GB recommended
- **Storage**: 20GB free space recommended
- **Graphics**: AMD/Intel preferred for Wayland, NVIDIA supported

## Comparison to Monolithic Script

### Advantages of Modular Approach
- ✅ Better error isolation and recovery
- ✅ Easier to maintain and debug
- ✅ Flexible partial installations
- ✅ Clear separation of concerns
- ✅ Individual script testing
- ✅ Granular progress tracking

### Migration from Old Script
The old `fedora-post-install.sh` is deprecated. Use the modular system:
```bash
# Old way (deprecated)
./scripts/setup/fedora-post-install.sh

# New way (recommended)
./scripts/fedora-setup/00-fedora-main.sh
```

## Contributing

When adding new functionality:
1. Follow existing script structure and patterns
2. Include comprehensive error handling
3. Add appropriate logging
4. Test with `--dry-run` first
5. Update this README if adding new scripts

## License

Part of the Evil Space dotfiles project. See main repository license.