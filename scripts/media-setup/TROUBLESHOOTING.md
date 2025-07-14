# 🩺 Troubleshooting Guide

Comprehensive solutions for common media server setup issues.

## Quick Diagnostics

### Check System Status
```bash
cd ~/dotfiles/scripts/media-setup
./master-setup.sh
# Choose option 4: "Show setup status"
```

### View Recent Logs
```bash
./master-setup.sh
# Choose option 9: "View logs"
```

### Check Individual Service
```bash
# Example: Check Sonarr
systemctl status sonarr
journalctl -u sonarr -f
```

## Common Issues

### 🔴 Prerequisites Failed

**Error:** "yay not found"
```bash
# Install yay AUR helper
sudo pacman -S --needed git base-devel
git clone https://aur.archlinux.org/yay.git
cd yay && makepkg -si
```

**Error:** "Cannot write to media directory"
```bash
# Fix permissions
sudo chown -R $USER:media /mnt/Media
sudo chmod -R 775 /mnt/Media
```

**Error:** "Low disk space warning"
- Free up space on `/mnt/Media` drive
- Ensure at least 10GB available

### 🔴 Package Installation Issues

**Error:** Package installation failed
```bash
# Update system first
sudo pacman -Syu

# Try installing manually
yay -S sonarr radarr prowlarr bazarr emby-server qbittorrent-nox

# Check for conflicting packages
pacman -Qo /usr/bin/sonarr
```

**Error:** AUR package build failed
```bash
# Clear package cache
yay -Sc

# Try building manually
cd /tmp
git clone https://aur.archlinux.org/sonarr.git
cd sonarr
makepkg -si
```

### 🔴 Service Startup Issues

**Error:** Service won't start
```bash
# Check service status
systemctl status sonarr
systemctl status emby-server

# Check for port conflicts
sudo ss -tlpn | grep :8989

# Reset service
sudo systemctl stop sonarr
sudo systemctl start sonarr
```

**Error:** Permission denied
```bash
# Fix service user permissions
sudo usermod -aG media sonarr
sudo usermod -aG media radarr
sudo usermod -aG media emby

# Restart services
sudo systemctl restart sonarr radarr emby-server
```

### 🔴 Port Conflicts

**Error:** "Port already in use"
```bash
# Find what's using the port
sudo ss -tlpn | grep :8989
sudo lsof -i :8989

# Kill conflicting process
sudo pkill -f "process-name"

# Or let the script assign a new port
# (Scripts automatically detect and use available ports)
```

### 🔴 API Key Issues

**Error:** "Could not extract API key"
```bash
# Check config file
sudo cat /var/lib/sonarr/config.xml | grep ApiKey

# Restart service and wait
sudo systemctl restart sonarr
sleep 30

# Re-run setup script
./04-sonarr/setup.sh
```

**Error:** API not accessible
```bash
# Check service is running
systemctl is-active sonarr

# Check API endpoint
curl -s http://localhost:8989/api/v3/system/status

# Check firewall
sudo ufw status
```

### 🔴 Download Directory Issues

**Error:** qBittorrent downloads to wrong location
```bash
# Check qBittorrent config
cat ~/.config/qBittorrent/qBittorrent.conf | grep SavePath

# Fix and restart
./02-qbittorrent/setup.sh
```

**Error:** Sonarr can't import downloads
```bash
# Check download completion path
ls -la /mnt/Media/Downloads/complete/

# Fix permissions
sudo chown -R $USER:media /mnt/Media/Downloads
sudo chmod -R 775 /mnt/Media/Downloads

# Check Sonarr download client settings
# Go to Sonarr → Settings → Download Clients
```

### 🔴 Integration Issues

**Error:** Prowlarr not connecting to Sonarr/Radarr
```bash
# Check API keys are available
cat shared/state.json | jq '.api_keys'

# Manual setup in Prowlarr
# Go to Prowlarr → Settings → Apps → Add Sonarr
# URL: http://localhost:8989
# API Key: (from state.json)
```

**Error:** Bazarr not finding Sonarr/Radarr
```bash
# Check Bazarr config
sudo cat /var/lib/bazarr/config/config.ini

# Update manually in Bazarr web interface
# Go to Bazarr → Settings → Sonarr
# IP: 127.0.0.1
# Port: 8989
# API Key: (from state.json)
```

### 🔴 File Permission Issues

**Error:** "Permission denied" accessing media files
```bash
# Fix all media permissions
~/dotfiles/scripts/media/media-manager.sh
# Choose option 5: "Check & Fix Media Permissions"

# Or manually:
sudo chown -R $USER:media /mnt/Media
sudo find /mnt/Media -type d -exec chmod 775 {} +
sudo find /mnt/Media -type f -exec chmod 664 {} +
```

**Error:** Service can't access files
```bash
# Add service users to media group
sudo usermod -aG media sonarr
sudo usermod -aG media radarr
sudo usermod -aG media emby
sudo usermod -aG media bazarr

# Add current user to media group
sudo usermod -aG media $USER

# Log out and back in for changes to take effect
```

### 🔴 Web Interface Issues

**Error:** Can't access web interface
```bash
# Check service is running
systemctl status sonarr

# Check port binding
sudo ss -tlpn | grep :8989

# Check firewall
sudo ufw allow 8989/tcp

# Try different browser or incognito mode
```

**Error:** Web interface loads but shows errors
```bash
# Clear browser cache and cookies
# Check browser developer console for errors
# Try accessing from another device on network
```

## Advanced Troubleshooting

### Reset Individual Component
```bash
./master-setup.sh
# Choose option 7: "Reset specific component"
# Select the problematic component
# Re-run its setup script
```

### Complete System Reset
```bash
./master-setup.sh
# Choose option 8: "Reset entire system state"
# This clears all progress - use as last resort
```

### Manual Service Management
```bash
# Stop all services
sudo systemctl stop sonarr radarr prowlarr bazarr emby-server
systemctl --user stop qbittorrent-nox

# Start services in order
./01-prerequisites/setup.sh
./02-qbittorrent/setup.sh
# ... continue with each script
```

### Debug Individual Scripts
```bash
# Run script with bash debug mode
bash -x ./04-sonarr/setup.sh

# Check script logs
tail -f logs/media-setup.log
```

## Getting Help

### Information to Gather
When seeking help, collect this information:

```bash
# System info
uname -a
cat /etc/os-release

# Service status
systemctl status sonarr radarr prowlarr bazarr emby-server
systemctl --user status qbittorrent-nox

# Setup state
cat shared/state.json | jq '.'

# Recent logs
tail -50 logs/media-setup.log

# Port usage
sudo ss -tlpn | grep -E ':(8989|7878|9696|6767|8096|9090)'
```

### Reset and Retry Process
1. Stop all services
2. Reset component state
3. Re-run setup script
4. Check logs for specific errors
5. Apply targeted fixes

### Prevention Tips
- Run `sudo pacman -Syu` before setup
- Ensure adequate disk space (>10GB free)
- Don't run scripts as root
- Wait for services to fully start before continuing
- Check logs after each step

---

**Still having issues?** Check the main README.md or consider using the master-setup.sh automatic retry options.