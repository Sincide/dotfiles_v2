# Prerequisites Setup - Development Log

## Overview
The prerequisites script establishes the foundation for the entire media server system. It validates the environment, installs required packages, sets up user permissions, and creates the necessary directory structure.

## Design Decisions

### State Management
- **Decision:** Use JSON state file for cross-script communication
- **Rationale:** Provides structured data that scripts can easily read/write
- **Implementation:** `shared/state.json` tracks completion status, ports, API keys, and issues

### User Group Strategy
- **Decision:** Create dedicated `media` group for all services
- **Rationale:** Simplifies permission management across multiple services
- **Implementation:** All service users and main user added to `media` group

### Directory Structure
- **Decision:** Separate complete/incomplete download directories
- **Rationale:** Prevents Sonarr from processing incomplete downloads
- **Implementation:** `/mnt/Media/Downloads/{complete,incomplete}`

### Package Management
- **Decision:** Use yay for AUR packages
- **Rationale:** Many media server packages are only available in AUR
- **Implementation:** Validate yay exists before proceeding

## Technical Implementation

### Validation Chain
1. **System Check:** Arch Linux + yay AUR helper
2. **Mount Points:** Media and backup directories exist and writable
3. **Packages:** All required packages installed
4. **Permissions:** User groups and directory permissions correct
5. **Services:** Systemd services available

### Error Handling
- **Non-blocking warnings:** Log but continue (e.g., low disk space)
- **Blocking errors:** Stop execution with clear remediation steps
- **Issue tracking:** All problems logged to state file with solutions

### Idempotency
- Safe to run multiple times
- Checks existing state before making changes
- Only performs necessary operations

## Key Functions

### `check_mount_points()`
- Validates media directory exists and is writable
- Checks available disk space (warns if < 10GB)
- Creates directories if missing (with user confirmation)
- Tests write permissions

### `setup_media_group()`
- Creates `media` group if missing
- Adds current user to media group
- Adds service users to media group
- Handles cases where users don't exist yet

### `validate_prerequisites()`
- Comprehensive final validation
- Checks all packages, directories, permissions
- Validates state file integrity
- Fails if any critical component missing

## Configuration Generated

### State File Structure
```json
{
  "version": "1.0.0",
  "timestamp": "2025-07-11T12:00:00Z",
  "setup_status": {
    "prerequisites": "completed"
  },
  "services": {},
  "ports": {},
  "api_keys": {},
  "paths": {
    "media_root": "/mnt/Media",
    "downloads_complete": "/mnt/Media/Downloads/complete",
    "downloads_incomplete": "/mnt/Media/Downloads/incomplete",
    "dotfiles_apps": "/home/user/dotfiles/apps"
  },
  "issues": []
}
```

### Directory Structure Created
```
/mnt/Media/
├── Downloads/
│   ├── complete/     # Finished downloads (for Sonarr/Radarr)
│   └── incomplete/   # Active downloads (qBittorrent temp)
├── TV Shows/         # Final TV show library
└── Movies/           # Final movie library

/home/user/dotfiles/apps/
├── qbittorrent/      # Config symlink targets
├── sonarr/
├── radarr/
└── ...
```

## Dependencies
- **Arch Linux:** Required for package management
- **yay:** AUR helper for installing packages
- **jq:** JSON manipulation in shell scripts
- **systemd:** Service management
- **sudo:** Privilege escalation for system changes

## Common Issues & Solutions

### Issue: "yay not found"
**Cause:** AUR helper not installed
**Solution:** Install yay manually:
```bash
sudo pacman -S --needed git base-devel
git clone https://aur.archlinux.org/yay.git
cd yay && makepkg -si
```

### Issue: "Cannot write to media directory"
**Cause:** Permission or mount problems
**Solution:** 
1. Check if drive is mounted: `mount | grep /mnt/Media`
2. Fix ownership: `sudo chown -R $USER:media /mnt/Media`
3. Fix permissions: `sudo chmod -R 775 /mnt/Media`

### Issue: "Low disk space warning"
**Cause:** < 10GB available on media drive
**Solution:** Free up space or mount larger drive

### Issue: "User not in media group"
**Cause:** Group membership not effective
**Solution:** Log out and back in, or reboot

## Testing Strategy

### Manual Testing
1. Run on fresh Arch Linux system
2. Run with missing prerequisites (verify error handling)
3. Run multiple times (verify idempotency)
4. Run with permission issues (verify recovery)

### Automated Validation
- Package presence verification
- Directory existence and permissions
- Group membership validation
- State file integrity check

## Future Improvements

### Planned Enhancements
- [ ] Support for non-Arch distributions
- [ ] Alternative AUR helpers (paru, etc.)
- [ ] Custom media directory locations
- [ ] Multiple media drives support

### Known Limitations
- Arch Linux only
- Requires yay AUR helper
- Hardcoded paths (partially configurable)
- No rollback mechanism

## Version History

### v1.0.0 (2025-07-11)
- Initial implementation
- Basic validation and setup
- State management system
- Error handling and logging
- Idempotent operation