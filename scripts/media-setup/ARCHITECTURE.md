# 🏗️ System Architecture

Deep dive into the modular media setup system design and implementation.

## Overview

The modular media setup system is designed around three core principles:
1. **State Awareness** - Scripts know what others have done
2. **Fault Tolerance** - Graceful error handling and recovery
3. **Modularity** - Each component is independent but coordinated

## System Components

```
┌─────────────────────────────────────────────────────────────┐
│                    Master Controller                        │
│                  (master-setup.sh)                         │
└─────────────────────────────┬───────────────────────────────┘
                              │
    ┌─────────────────────────┼─────────────────────────┐
    │                         │                         │
    v                         v                         v
┌─────────┐             ┌─────────┐               ┌─────────┐
│ Setup   │             │ Shared  │               │  State  │
│Scripts  │◄────────────┤Utilities│──────────────►│Management│
│         │             │         │               │         │
└─────────┘             └─────────┘               └─────────┘
```

## Data Flow Architecture

### State Management
```json
{
  "version": "1.0.0",
  "timestamp": "2025-07-11T12:00:00Z",
  "setup_status": {
    "prerequisites": "completed",
    "qbittorrent": "completed",
    "prowlarr": "running",
    "sonarr": "pending"
  },
  "services": {
    "qbittorrent": "running",
    "prowlarr": "running"
  },
  "ports": {
    "qbittorrent": 9090,
    "prowlarr": 9696,
    "sonarr": 8989
  },
  "api_keys": {
    "prowlarr": "abc123...",
    "sonarr": "def456..."
  },
  "paths": {
    "media_root": "/mnt/Media",
    "downloads_complete": "/mnt/Media/Downloads/complete"
  },
  "issues": [
    {
      "component": "sonarr",
      "issue": "API not accessible",
      "solution": "Check service status",
      "timestamp": "2025-07-11T12:05:00Z"
    }
  ]
}
```

### Script Communication Flow
```
Prerequisites ──► qBittorrent ──► Prowlarr ──► Sonarr/Radarr ──► Bazarr ──► Emby ──► Integration
     │               │              │              │              │         │         │
     ▼               ▼              ▼              ▼              ▼         ▼         ▼
   State          State          State          State          State     State     State
   Update         Update         Update         Update         Update    Update    Update
```

## Component Architecture

### Shared System (`shared/`)

#### `config.sh` - Global Configuration
- Environment variables and constants
- Service definitions and mappings
- Path configurations
- Color definitions for output

#### `utils.sh` - Common Functions
- **Logging**: Structured logging with components
- **State Management**: JSON read/write operations
- **Validation**: System and dependency checking
- **Service Management**: Systemd service control
- **Error Handling**: Issue tracking and solutions

### Individual Setup Scripts

Each script follows this standardized structure:

```bash
#!/bin/bash
export SCRIPT_COMPONENT="SERVICE_NAME"
source "../shared/utils.sh"

setup_service() {
    show_header "Service" "Description"
    check_prerequisites "service"
    check_dependencies "service" "dep1" "dep2"
    
    set_setup_status "service" "running"
    
    # Step-by-step setup with validation
    install_service
    configure_service
    setup_service_systemd
    extract_api_key
    validate_service
    
    set_setup_status "service" "completed"
    show_summary "Service"
}
```

### Master Controller (`master-setup.sh`)

#### Menu System
- Interactive navigation
- Status display
- Log viewing
- Component reset capabilities

#### Orchestration Logic
- Sequential execution with dependency checking
- Failure handling and recovery options
- Progress tracking and resumption

## Design Patterns

### 1. State Machine Pattern
Each component progresses through states:
- `pending` → `running` → `completed`
- `failed` state with recovery paths
- State persistence across script runs

### 2. Dependency Injection
- Services declare their dependencies
- Automatic validation before execution
- Clear error messages for missing prerequisites

### 3. Command Pattern
- Each script encapsulates a complete setup operation
- Idempotent operations (safe to run multiple times)
- Rollback capabilities where possible

### 4. Observer Pattern
- State changes are logged and tracked
- Issues are collected and can be displayed
- Progress is visible across the entire system

## Error Handling Strategy

### Three-Tier Error System

#### 1. Warnings (Non-blocking)
- Log and continue
- Example: Low disk space, missing optional features

#### 2. Recoverable Errors
- Stop current operation
- Provide clear remediation steps
- Allow retry after manual intervention

#### 3. Fatal Errors
- Stop entire setup process
- Provide detailed diagnostics
- Require manual intervention

### Issue Tracking
```bash
add_issue() {
    local component="$1"
    local issue="$2"
    local solution="$3"
    
    # Stores in state.json with timestamp
    # Displayed in troubleshooting interfaces
    # Can be cleared when resolved
}
```

## Service Integration Architecture

### API Connection Model
```
Prowlarr (Central Hub)
    ├── Connects to: Sonarr, Radarr
    └── Provides: Unified search across indexers

Sonarr/Radarr (Content Managers)
    ├── Connects to: Prowlarr (search), qBittorrent (download), Emby (notify)
    └── Provides: Automated content management

Bazarr (Subtitle Manager)
    ├── Connects to: Sonarr, Radarr
    └── Provides: Automatic subtitle downloading

qBittorrent (Download Client)
    ├── Connected from: Sonarr, Radarr
    └── Provides: Torrent downloading with categories

Emby (Media Server)
    ├── Connected from: Sonarr, Radarr (notifications)
    └── Provides: Media streaming and library management
```

### Data Flow for Adding Content
```
1. User adds show in Sonarr
2. Sonarr searches via Prowlarr
3. Prowlarr queries configured indexers
4. Results returned to Sonarr
5. Sonarr sends torrent to qBittorrent
6. qBittorrent downloads to /Downloads/complete
7. Sonarr imports and moves to /TV Shows
8. Sonarr notifies Emby of new content
9. Bazarr detects new file and adds subtitles
10. Emby scans and makes available for streaming
```

## File System Architecture

### Directory Structure
```
/mnt/Media/
├── Downloads/
│   ├── complete/          # Finished downloads (Sonarr/Radarr import from here)
│   └── incomplete/        # Active downloads (qBittorrent working directory)
├── TV Shows/              # Final TV show library (Emby scans this)
│   └── Show Name/
│       └── Season 01/
│           └── Show - S01E01.mkv
└── Movies/                # Final movie library (Emby scans this)
    └── Movie Name (2023)/
        └── Movie Name (2023).mkv

/home/user/dotfiles/apps/  # Configuration management
├── qbittorrent/
├── sonarr/
├── radarr/
└── ...                    # Symlinked to actual config locations
```

### Permission Model
```
User Groups:
- media (main group for shared access)
  ├── martin (primary user)
  ├── sonarr (service user)
  ├── radarr (service user)
  ├── emby (service user)
  └── bazarr (service user)

Directory Permissions:
- /mnt/Media: 775 (user:media)
- Downloads: 775 (user:media)
- TV Shows: 775 (user:media)
- Movies: 775 (user:media)
```

## Scalability Considerations

### Horizontal Scaling
- Multiple indexers in Prowlarr
- Multiple download clients (future enhancement)
- Multiple media libraries

### Performance Optimization
- Service startup ordering
- Port conflict resolution
- Resource usage monitoring

### Maintenance Automation
- Log rotation
- State file cleanup
- Service health monitoring

## Security Model

### Network Security
- Services bind to localhost only
- API keys for authentication
- No external network exposure by default

### File System Security
- Least privilege access
- Service user isolation
- Group-based permission model

### Configuration Security
- API keys stored in protected state file
- Config files with appropriate permissions
- No hardcoded credentials in scripts

## Extensibility

### Adding New Services
1. Create new setup script following template
2. Add service definition to `shared/config.sh`
3. Update master controller menu
4. Add integration points in `08-integration/`

### Custom Configurations
- Override variables in `shared/config.sh`
- Custom paths and settings
- Additional quality profiles and indexers

### Plugin Architecture
- Hook system for custom actions
- Pre/post setup scripts
- Custom validation functions

---

This architecture ensures the system is maintainable, scalable, and robust while providing clear separation of concerns and comprehensive error handling.