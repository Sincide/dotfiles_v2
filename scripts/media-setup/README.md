# 🚀 Modular Media Setup System

An intelligent, state-aware system for setting up a complete automated media server with separate scripts for each component.

## 🎯 Overview

This system replaces the monolithic media-manager.sh with focused, intelligent scripts that:
- ✅ **Know what other scripts have done** (state-aware)
- ✅ **Provide detailed logging and error handling**
- ✅ **Are safe to run multiple times** (idempotent)
- ✅ **Give clear error messages and solutions**
- ✅ **Handle dependencies automatically**

## 📁 Structure

```
media-setup/
├── shared/                    # Shared utilities and state management
│   ├── config.sh             # Global configuration
│   ├── utils.sh              # Common functions
│   └── state.json            # System state tracking
├── 01-prerequisites/         # System foundation
├── 02-qbittorrent/          # Download client
├── 03-prowlarr/             # Indexer manager
├── 04-sonarr/               # TV show manager
├── 05-radarr/               # Movie manager
├── 06-bazarr/               # Subtitle manager
├── 07-emby/                 # Media server
├── 08-integration/          # Connect everything together
└── logs/                    # Detailed logs
```

## 🚀 Quick Start

### For New Installations:
```bash
cd ~/dotfiles/scripts/media-setup

# Step 1: System foundation
./01-prerequisites/setup.sh

# Step 2: Download client
./02-qbittorrent/setup.sh

# Step 3: Search engine
./03-prowlarr/setup.sh

# Continue with remaining scripts...
```

### For Existing Installations:
```bash
# Fix leftover download folders
./02-qbittorrent/setup.sh
```

## 📋 Setup Order

**Important:** Run scripts in this exact order:

1. **01-prerequisites** - System foundation (required first)
2. **02-qbittorrent** - Download client
3. **03-prowlarr** - Search indexers
4. **04-sonarr** - TV show automation
5. **05-radarr** - Movie automation  
6. **06-bazarr** - Subtitle automation
7. **07-emby** - Media server
8. **08-integration** - Connect everything together

## 🧠 Intelligence Features

### State Awareness
- Each script knows what others have done
- Prevents running scripts out of order
- Tracks configuration and API keys
- Remembers port assignments

### Error Handling
- Clear error messages with solutions
- Issues tracking with remediation steps
- Automatic conflict detection and resolution
- Safe rollback capabilities

### Validation
- Comprehensive validation after each step
- Service health monitoring
- Configuration verification
- Dependency checking

## 📊 State Tracking

The system maintains a `shared/state.json` file that tracks:
- Setup completion status
- Service ports and URLs
- API keys and configuration paths
- Outstanding issues and solutions
- File paths and permissions

## 🔧 Individual Script Features

### 01-Prerequisites
- ✅ System compatibility checking
- ✅ Package installation
- ✅ User group management
- ✅ Directory structure creation
- ✅ Permission setup

### 02-qBittorrent  
- ✅ Intelligent port detection
- ✅ Separate download directories
- ✅ Security configuration
- ✅ Leftover folder cleanup
- ✅ Service management

### 03-Prowlarr (Coming Soon)
- 🔄 Indexer configuration
- 🔄 API key generation
- 🔄 Search provider setup

### 04-Sonarr (Coming Soon)
- 🔄 Quality profiles
- 🔄 Root folder configuration
- 🔄 Download client connection

### 05-Radarr (Coming Soon)
- 🔄 Movie quality settings
- 🔄 Library organization
- 🔄 Automatic imports

### 06-Bazarr (Coming Soon)
- 🔄 Subtitle providers
- 🔄 Language preferences
- 🔄 Automatic syncing

### 07-Emby (Coming Soon)
- 🔄 Library setup
- 🔄 User management
- 🔄 Metadata configuration

### 08-Integration (Coming Soon)
- 🔄 API connections
- 🔄 Webhook setup
- 🔄 Final validation

## 🩺 Troubleshooting

### Check System State
```bash
# View current setup status
cat shared/state.json | jq '.setup_status'

# Check for issues
cat shared/state.json | jq '.issues'

# View service status
cat shared/state.json | jq '.services'
```

### Common Issues

**Script won't run:** Check prerequisites first
```bash
./01-prerequisites/setup.sh
```

**Port conflicts:** Scripts automatically detect and assign new ports

**Permission errors:** Scripts fix permissions automatically

**Service not starting:** Check logs in `logs/media-setup.log`

## 📝 Logging

All scripts create detailed logs in `logs/media-setup.log` with:
- Timestamped entries
- Component identification  
- Success/error tracking
- Issue resolution steps

## 🎯 Next Steps

Currently implemented:
- ✅ Prerequisites setup
- ✅ qBittorrent configuration

Coming next:
- 🔄 Prowlarr setup script
- 🔄 Sonarr setup script
- 🔄 Complete integration system

## 💡 Philosophy

This modular approach ensures:
- **Clarity:** Each script has a single, clear purpose
- **Reliability:** State tracking prevents conflicts
- **Maintainability:** Easy to update individual components
- **User-Friendly:** Clear error messages and solutions
- **Automation:** Intelligent defaults with manual override options

---

*This system replaces the monolithic media-manager.sh with a more intelligent, maintainable solution.*