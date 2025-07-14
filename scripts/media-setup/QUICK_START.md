# 🚀 Quick Start Guide

Get your media server running in under 10 minutes!

## Prerequisites
- Arch Linux or Arch-based distro
- yay AUR helper installed
- sudo privileges
- `/mnt/Media` directory (or will be created)

## Option 1: Full Automatic Setup (Recommended)

```bash
cd ~/dotfiles/scripts/media-setup
./master-setup.sh
# Choose option 1: "Run complete setup"
```

**That's it!** The system will automatically:
- ✅ Install all packages
- ✅ Configure all services  
- ✅ Set up download directories
- ✅ Create API connections
- ✅ Fix your leftover folder issue

## Option 2: Step-by-Step Setup

```bash
cd ~/dotfiles/scripts/media-setup

# 1. System foundation
./01-prerequisites/setup.sh

# 2. Download client (fixes leftover folders!)
./02-qbittorrent/setup.sh

# 3. Search engine
./03-prowlarr/setup.sh

# 4. TV show manager
./04-sonarr/setup.sh

# 5. Movie manager
./05-radarr/setup.sh

# 6. Subtitle manager
./06-bazarr/setup.sh

# 7. Media server
./07-emby/setup.sh

# 8. Connect everything
./08-integration/setup.sh
```

## Option 3: Fix Existing Setup

If you just want to fix leftover download folders:

```bash
cd ~/dotfiles/scripts/media-setup
./02-qbittorrent/setup.sh
```

## What You Get

After setup completes, you'll have:

| Service | URL | Purpose |
|---------|-----|---------|
| qBittorrent | http://localhost:9090 | Download client |
| Prowlarr | http://localhost:9696 | Search indexers |
| Sonarr | http://localhost:8989 | TV show automation |
| Radarr | http://localhost:7878 | Movie automation |
| Bazarr | http://localhost:6767 | Subtitle automation |
| Emby | http://localhost:8096 | Media server |

**Default qBittorrent credentials:** admin/password

## Post-Setup (5 minutes)

1. **Complete Emby Setup**
   - Go to http://localhost:8096
   - Create admin account
   - Add libraries pointing to `/mnt/Media/TV Shows` and `/mnt/Media/Movies`

2. **Add Search Providers**
   - Go to Prowlarr → Indexers → Add
   - Add 1337x, TorrentGalaxy, etc.

3. **Test the System**
   - Go to Sonarr → Series → Add New
   - Search for a TV show and add it
   - Watch the magic happen!

## Troubleshooting

**Setup failed?**
```bash
# Check status
./master-setup.sh
# Choose option 4: "Show setup status"

# View logs  
./master-setup.sh
# Choose option 9: "View logs"
```

**Services not starting?**
```bash
# Reset and try again
./master-setup.sh
# Choose option 3: "Resume from last incomplete step"
```

**Permission issues?**
```bash
# Fix permissions
~/dotfiles/scripts/media/media-manager.sh
# Choose option 5
```

## Success Indicators

✅ **All services show green status**  
✅ **Can access all web interfaces**  
✅ **Download directories exist and are writable**  
✅ **API keys are generated and stored**  
✅ **No leftover download folders in main media directory**

## Next Steps

1. Add your favorite TV shows in Sonarr
2. Add movies in Radarr  
3. Configure subtitle languages in Bazarr
4. Enjoy automatic media management!

---

**Need help?** Check the detailed README.md or use the master-setup.sh troubleshooting options.