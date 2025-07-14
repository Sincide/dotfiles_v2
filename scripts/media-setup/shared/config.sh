#!/bin/bash

# #############################################################################
# Shared Configuration for Modular Media Setup System
# This file contains all shared variables and paths used across all scripts
# #############################################################################

# === GLOBAL CONFIGURATION ===
export MEDIA_SETUP_VERSION="1.0.0"
export MEDIA_SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export SHARED_DIR="$MEDIA_SETUP_DIR/shared"
export STATE_FILE="$SHARED_DIR/state.json"
export LOG_DIR="$MEDIA_SETUP_DIR/logs"

# === MEDIA PATHS ===
export MEDIA_ROOT="/mnt/Media"
export DOWNLOADS_ROOT="$MEDIA_ROOT/Downloads"
export DOWNLOADS_COMPLETE="$DOWNLOADS_ROOT/complete"
export DOWNLOADS_INCOMPLETE="$DOWNLOADS_ROOT/incomplete"
export TV_SHOWS_PATH="$MEDIA_ROOT/TV Shows"
export MOVIES_PATH="$MEDIA_ROOT/Movies"

# === BACKUP PATHS ===
export BACKUP_ROOT="/mnt/Stuff/backups"
export CONFIG_BACKUP_DIR="$BACKUP_ROOT/media-configs"

# === SYSTEM CONFIG ===
export MEDIA_GROUP="media"
export MEDIA_USER="$(logname 2>/dev/null || echo $USER)"

# === SERVICE DEFINITIONS ===
declare -A SERVICES=(
    ["qbittorrent"]="9090:/home/$MEDIA_USER/.config/qBittorrent/qBittorrent.conf:$MEDIA_USER"
    ["prowlarr"]="9696:/var/lib/prowlarr/config.xml:prowlarr"
    ["sonarr"]="8989:/var/lib/sonarr/config.xml:sonarr"
    ["radarr"]="7878:/var/lib/radarr/config.xml:radarr"
    ["bazarr"]="6767:/var/lib/bazarr/config/config.ini:bazarr"
    ["emby-server"]="8096:/var/lib/emby/config/system.xml:emby"
)

# === PACKAGE DEFINITIONS ===
export REQUIRED_PACKAGES=(
    "qbittorrent-nox"
    "prowlarr"
    "sonarr" 
    "radarr"
    "bazarr"
    "emby-server"
    "subliminal"
    "python-ffsubsync"
    "ffmpeg"
    "jq"
    "curl"
)

# === DOTFILES INTEGRATION ===
export DOTFILES_DIR="/home/$MEDIA_USER/dotfiles"
export DOTFILES_APPS_DIR="$DOTFILES_DIR/apps"

# === COLOR DEFINITIONS ===
export C_RESET='\033[0m'
export C_RED='\033[0;31m'
export C_GREEN='\033[0;32m'
export C_YELLOW='\033[0;33m'
export C_BLUE='\033[0;34m'
export C_MAGENTA='\033[0;35m'
export C_CYAN='\033[0;36m'
export C_WHITE='\033[0;37m'
export C_BOLD='\033[1m'

# === SETUP PHASES ===
export SETUP_PHASES=(
    "01-prerequisites"
    "02-qbittorrent" 
    "03-prowlarr"
    "04-sonarr"
    "05-radarr"
    "06-bazarr"
    "07-emby"
    "08-integration"
)

# Create necessary directories
mkdir -p "$LOG_DIR" "$CONFIG_BACKUP_DIR"

# Initialize state file if it doesn't exist
if [[ ! -f "$STATE_FILE" ]]; then
    cat > "$STATE_FILE" << 'EOF'
{
  "version": "1.0.0",
  "timestamp": "",
  "setup_status": {
    "prerequisites": "pending",
    "qbittorrent": "pending",
    "prowlarr": "pending", 
    "sonarr": "pending",
    "radarr": "pending",
    "bazarr": "pending",
    "emby": "pending",
    "integration": "pending"
  },
  "services": {},
  "ports": {},
  "api_keys": {},
  "paths": {},
  "issues": []
}
EOF
fi