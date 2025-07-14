# Prerequisites Setup

## Purpose
Establishes the foundation for the entire media server system by validating the environment, installing packages, and setting up permissions.

## What This Script Does

✅ **System Validation**
- Verifies Arch Linux environment
- Checks for yay AUR helper
- Validates mount points and disk space

✅ **Package Installation**  
- Installs all required media server packages
- Handles AUR packages automatically
- Validates installation success

✅ **Permission Setup**
- Creates `media` group for shared access
- Adds users to appropriate groups
- Sets up directory permissions

✅ **Directory Structure**
- Creates media library directories
- Sets up download directories (complete/incomplete)
- Establishes dotfiles configuration structure

✅ **State Initialization**
- Creates shared state tracking system
- Initializes logging infrastructure
- Prepares for subsequent scripts

## Usage

```bash
# Make executable
chmod +x setup.sh

# Run setup
./setup.sh
```

## Requirements

- Arch Linux or Arch-based distribution
- yay AUR helper installed
- sudo privileges
- `/mnt/Media` mount point (or will be created)

## What Gets Installed

**Core Packages:**
- qbittorrent-nox
- prowlarr, sonarr, radarr, bazarr
- emby-server
- subliminal, python-ffsubsync, ffmpeg
- jq, curl

## Directory Structure Created

```
/mnt/Media/
├── Downloads/
│   ├── complete/     # For completed downloads
│   └── incomplete/   # For active downloads
├── TV Shows/         # Final TV library
└── Movies/           # Final movie library

/home/user/dotfiles/apps/
├── qbittorrent/      # Config files
├── sonarr/
├── radarr/
└── ...
```

## Post-Setup

After successful completion:
1. All required packages are installed
2. `media` group exists with proper users
3. Directory structure is ready
4. State tracking is initialized
5. Ready for application-specific setup scripts

## Next Steps

Run the next script in sequence:
```bash
../02-qbittorrent/setup.sh
```

## Troubleshooting

**Script won't start:**
- Ensure you're not running as root
- Check if yay is installed
- Verify you have sudo privileges

**Permission errors:**
- Log out and back in (group changes)
- Check mount point ownership
- Verify media directory is writable

**Package installation fails:**
- Update system: `sudo pacman -Syu`
- Check internet connection
- Verify AUR access

## Files Modified

- `/home/$USER/dotfiles/apps/` (created)
- `/mnt/Media/` (created/verified)
- `../shared/state.json` (initialized)
- System groups (media group added)

## Safe to Re-run

Yes! This script is idempotent and safe to run multiple times. It will:
- Skip already completed steps
- Validate existing configuration
- Only make necessary changes
- Update state tracking