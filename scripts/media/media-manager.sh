#!/bin/bash

# #############################################################################
#
# Intelligent Media Server Management Script for Arch Linux
#
# This script is a comprehensive tool to install, manage, back up, and
# restore the full Sonarr/Radarr/Emby media server stack. It intelligently
# handles existing installations, automatically resolves port conflicts, and
# can fix media library file permissions.
#
# Author: Gemini
# Version: 2.3
#
# #############################################################################

# --- Configuration ---
BACKUP_BASE_DIR="/mnt/Stuff/backups"
DEFAULT_MEDIA_DIR="/mnt/Media"
MEDIA_GROUP="media" # The user group for media file permissions

# --- Script Setup ---
set -o pipefail

# --- Color Definitions ---
C_RESET='\033[0m'
C_RED='\033[0;31m'
C_GREEN='\033[0;32m'
C_YELLOW='\033[0;33m'
C_BLUE='\033[0;34m'
C_CYAN='\033[0;36m'

# --- Application Definitions ---
# Format: "Service Name"="DefaultPort:ConfigFile:User:BackupDir"
declare -A SERVICES_INFO=(
    ["qbittorrent-nox"]="9090:/var/lib/qbittorrent-nox/.config/qBittorrent/qBittorrent.conf:qbittorrent-nox:/var/lib/qbittorrent-nox/.config/qBittorrent"
    ["sonarr"]="8989:/var/lib/sonarr/config.xml:sonarr:/var/lib/sonarr"
    ["radarr"]="7878:/var/lib/radarr/config.xml:radarr:/var/lib/radarr"
    ["prowlarr"]="9696:/var/lib/prowlarr/config.xml:prowlarr:/var/lib/prowlarr"
    ["emby-server"]="8096:/var/lib/emby/config/system.xml:emby:/var/lib/emby"
)

# --- Helper Functions ---
info() { echo -e "${C_BLUE}INFO:${C_RESET} $1"; }
success() { echo -e "${C_GREEN}SUCCESS:${C_RESET} $1"; }
warn() { echo -e "${C_YELLOW}WARNING:${C_RESET} $1"; }
fail() { echo -e "${C_RED}ERROR:${C_RESET} $1" >&2; exit 1; }
confirm() {
    read -p "$1 (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Operation cancelled."
        exit 0
    fi
}

check_mount_point() {
    local path_to_check=$1
    local purpose=$2
    if [ ! -d "$path_to_check" ]; then
        fail "The directory '${C_CYAN}${path_to_check}${C_RESET}' for ${purpose} does not exist. Please ensure your external drive is mounted correctly before proceeding."
    fi
}


# --- Core Functions ---

do_install_or_configure() {
    info "Starting Intelligent Installation and Configuration Process..."
    
    if ! command -v yay &> /dev/null; then fail "'yay' not found. Please install an AUR helper."; fi
    success "AUR helper 'yay' found."

    # CORRECTED package names
    local required_packages=("sonarr" "radarr" "prowlarr" "emby-server" "qbittorrent-nox" "subliminal" "python-ffsubsync" "ffmpeg")
    local packages_to_install=()
    info "Checking for required packages..."
    for pkg in "${required_packages[@]}"; do
        if ! pacman -Q "$pkg" &> /dev/null; then packages_to_install+=("$pkg"); fi
    done

    if [ ${#packages_to_install[@]} -gt 0 ]; then
        warn "The following packages are missing: ${C_CYAN}${packages_to_install[*]}${C_RESET}"
        confirm "Do you want to proceed with the installation?"
        yay -S --noconfirm "${packages_to_install[@]}"
    else
        success "All required packages are already installed."
    fi

    info "Analyzing existing configurations and ports..."
    declare -A current_ports
    for service_name in "${!SERVICES_INFO[@]}"; do
        local details=${SERVICES_INFO[$service_name]}
        local default_port=$(echo "$details" | cut -d':' -f1)
        local config_path=$(echo "$details" | cut -d':' -f2)
        local discovered_port=$default_port

        if [ -f "$config_path" ]; then
            info "Found existing config for ${C_CYAN}$service_name${C_RESET}. Reading current port..."
            if [[ "$service_name" == "qbittorrent-nox" ]]; then
                discovered_port=$(grep -oP 'WebUI\\Port=\K[0-9]+' "$config_path" || echo "$default_port")
            else
                discovered_port=$(grep -oP '(?<=<Port>)\d+(?=</Port>)' "$config_path" || grep -oP '(?<=<PublicPort>)\d+(?=</PublicPort>)' "$config_path" || echo "$default_port")
            fi
            success "Discovered ${C_CYAN}$service_name${C_RESET} is configured to use port ${C_YELLOW}$discovered_port${C_RESET}."
        fi
        current_ports[$service_name]=$discovered_port
    done

    info "Verifying services and resolving conflicts..."
    for service_name in "${!SERVICES_INFO[@]}"; do
        local port=${current_ports[$service_name]}
        local config_path=$(echo "${SERVICES_INFO[$service_name]}" | cut -d':' -f2)
        
        echo "--------------------------------------------------"
        info "Processing service: ${C_CYAN}${service_name}${C_RESET}"

        local pid_using_port=$(sudo ss -tlpn | grep ":$port " | sed 's/.*pid=\([0-9]*\),.*/\1/')
        local service_pid=$(systemctl show --property MainPID --value "$service_name.service" 2>/dev/null || echo 0)

        if [[ -n "$pid_using_port" && "$pid_using_port" != "$service_pid" ]]; then
            warn "Port ${C_YELLOW}$port${C_RESET} is in use by another process (PID: $pid_using_port)."
            local new_port=$port
            while sudo ss -tlpn | grep -q ":$new_port "; do ((new_port++)); done
            warn "Assigning new available port: ${C_GREEN}$new_port${C_RESET}"
            
            info "Automatically updating config file: ${C_CYAN}$config_path${C_RESET}"
            if [[ "$service_name" == "qbittorrent-nox" ]]; then
                sudo sed -i "s/WebUI\\\\Port=.*/WebUI\\\\Port=$new_port/" "$config_path"
            else
                sudo sed -i "s|<Port>.*</Port>|<Port>$new_port</Port>|g" "$config_path"
                sudo sed -i "s|<PublicPort>.*</PublicPort>|<PublicPort>$new_port</PublicPort>|g" "$config_path"
            fi
            port=$new_port
        fi

        if systemctl is-active --quiet "$service_name.service"; then
            success "${service_name} is already running on port ${C_YELLOW}$port${C_RESET}."
        else
            info "Enabling and starting ${service_name}.service..."
            sudo systemctl enable --now "$service_name.service"
            success "${service_name} has been started on port ${C_YELLOW}$port${C_RESET}."
        fi
    done
    echo "--------------------------------------------------"
    success "Installation and configuration complete!"
}

do_backup() {
    info "Starting Server Configuration Backup..."
    check_mount_point "$BACKUP_BASE_DIR" "backups"
    confirm "This will stop all media services temporarily. Proceed?"
    
    local service_names=("${!SERVICES_INFO[@]}")
    local backup_dirs=()
    for service_name in "${service_names[@]}"; do
        backup_dirs+=("$(echo "${SERVICES_INFO[$service_name]}" | cut -d':' -f4)")
    done
    
    info "Stopping services..."
    sudo systemctl stop "${service_names[@]/%/.service}"
    success "Services stopped."

    local timestamp=$(date +"%Y-%m-%d_%H-%M-%S")
    local backup_file="$BACKUP_BASE_DIR/media_server_config_backup_${timestamp}.tar.gz"
    info "Creating backup archive at ${C_CYAN}$backup_file${C_RESET}..."
    
    local tar_paths=()
    for dir in "${backup_dirs[@]}"; do tar_paths+=("${dir#\/}"); done
    
    sudo tar -czpf "$backup_file" -C / "${tar_paths[@]}"
    sudo chown "$(logname):$(logname)" "$backup_file"
    
    success "Backup created successfully."
    ls -lh "$backup_file"

    info "Restarting services..."
    sudo systemctl start "${service_names[@]/%/.service}"
    success "Services restarted."
}

do_restore() {
    info "Starting Server Configuration Restore..."
    check_mount_point "$BACKUP_BASE_DIR" "backups"
    
    if [ -z "$(ls -A "$BACKUP_BASE_DIR"/*.tar.gz 2>/dev/null)" ]; then
        fail "No backup files found in ${C_CYAN}$BACKUP_BASE_DIR${C_RESET}"
    fi

    info "Please choose a backup file to restore:"
    select backup_file in "$BACKUP_BASE_DIR"/*.tar.gz; do
        if [ -n "$backup_file" ]; then break; else echo "Invalid selection."; fi
    done

    warn "This will OVERWRITE all current configurations with data from:"
    warn "${C_CYAN}$(basename "$backup_file")${C_RESET}"
    confirm "Are you absolutely sure you want to proceed?"

    local service_names=("${!SERVICES_INFO[@]}")

    info "Stopping services..."
    sudo systemctl stop "${service_names[@]/%/.service}"
    success "Services stopped."

    info "Restoring from backup..."
    sudo tar -xpf "$backup_file" -C /
    success "Files restored."

    info "Fixing ownership and permissions (CRITICAL STEP)..."
    for service_name in "${!SERVICES_INFO[@]}"; do
        local user=$(echo "${SERVICES_INFO[$service_name]}" | cut -d':' -f3)
        local chown_path="/var/lib/$user"
        info "Setting ownership for ${C_CYAN}$chown_path${C_RESET} to ${C_YELLOW}$user:$user${C_RESET}"
        sudo chown -R "$user:$user" "$chown_path"
    done
    success "Permissions fixed."

    info "Restarting services..."
    sudo systemctl start "${service_names[@]/%/.service}"
    success "Services restarted."
    success "Restore complete!"
}

do_fix_media_permissions() {
    info "Fixing Media Library Permissions..."
    read -p "Enter the path to your media library [${DEFAULT_MEDIA_DIR}]: " media_dir
    media_dir=${media_dir:-$DEFAULT_MEDIA_DIR}

    check_mount_point "$media_dir" "your media library"

    info "Ensuring group '${C_CYAN}${MEDIA_GROUP}${C_RESET}' exists..."
    if ! getent group "$MEDIA_GROUP" >/dev/null; then
        sudo groupadd "$MEDIA_GROUP"
        success "Group '${MEDIA_GROUP}' created."
    else
        success "Group '${MEDIA_GROUP}' already exists."
    fi

    info "Assigning users to the '${C_CYAN}${MEDIA_GROUP}${C_RESET}' group..."
    local users_to_add=("$(logname)")
    for service_name in "${!SERVICES_INFO[@]}"; do
        users_to_add+=("$(echo "${SERVICES_INFO[$service_name]}" | cut -d':' -f3)")
    done
    
    for user in "${users_to_add[@]}"; do
        if ! groups "$user" | grep -q "\b$MEDIA_GROUP\b"; then
            info "Adding user ${C_YELLOW}$user${C_RESET} to group ${C_CYAN}$MEDIA_GROUP${C_RESET}..."
            sudo usermod -aG "$MEDIA_GROUP" "$user"
        fi
    done
    success "All necessary users are in the '${MEDIA_GROUP}' group."

    warn "This will recursively change permissions for the entire directory:"
    warn "${C_CYAN}$media_dir${C_RESET}"
    confirm "Do you want to proceed?"

    info "Applying permissions..."
    sudo chown -R :"${MEDIA_GROUP}" "$media_dir"
    sudo find "$media_dir" -type d -exec chmod 775 {} +
    sudo find "$media_dir" -type f -exec chmod 664 {} +
    success "Media library permissions have been set correctly."
}


do_fix_subtitles() {
    info "Starting Subtitle Fixer..."
    read -p "Enter the path to your media library [${DEFAULT_MEDIA_DIR}]: " media_dir
    media_dir=${media_dir:-$DEFAULT_MEDIA_DIR}

    check_mount_point "$media_dir" "your media library"

    info "Scanning for videos in ${C_CYAN}$media_dir${C_RESET}..."
    find "$media_dir" -type f \( -iname "*.mkv" -o -iname "*.mp4" -o -iname "*.avi" \) | while read -r video_file; do
        echo "--------------------------------------------------"
        info "Processing: ${C_CYAN}$video_file${C_RESET}"

        local video_basename="${video_file%.*}"
        local subtitle_file="${video_basename}.en.srt"

        if [ -f "$subtitle_file" ]; then
            success "Subtitle already exists. Skipping download."
        else
            info "No subtitle found. Attempting to download with Subliminal..."
            subliminal download -l en "$video_file"
        fi

        if [ -f "$subtitle_file" ]; then
            local synced_subtitle_file="${video_basename}.en.synced.srt"
            info "Attempting to synchronize with ffsubsync..."
            if ffsubsync "$video_file" -i "$subtitle_file" -o "$synced_subtitle_file"; then
                success "ffsubsync completed."
                mv -f "$synced_subtitle_file" "$subtitle_file"
                info "Replaced original subtitle with synced version."
            else
                warn "ffsubsync failed. The original subtitle has been kept."
                rm -f "$synced_subtitle_file"
            fi
        else
            warn "No subtitle file found to sync."
        fi
    done
    success "Subtitle fixing process complete."
}

do_setup_downloads_and_cleanup() {
    info "Setting up Download Directories and Cleaning Up Leftover Folders..."
    
    # Create download directories
    info "Creating download directories..."
    mkdir -p "$DEFAULT_MEDIA_DIR/Downloads/complete"
    mkdir -p "$DEFAULT_MEDIA_DIR/Downloads/incomplete"
    
    # Set proper permissions
    info "Setting permissions for download directories..."
    chown -R "$(logname):$MEDIA_GROUP" "$DEFAULT_MEDIA_DIR/Downloads"
    chmod -R 775 "$DEFAULT_MEDIA_DIR/Downloads"
    success "Download directories created and configured."
    
    # Clean up leftover torrent folders
    info "Scanning for leftover download folders..."
    local cleanup_patterns=(
        "*eztv*"
        "*RARBG*"
        "*edge2020*"
        "*x265-*"
        "*1080p*BluRay*"
        "*720p*BluRay*"
        "*HDTV*"
        "*WEB-DL*"
        "*WEBRip*"
    )
    
    local found_folders=()
    for pattern in "${cleanup_patterns[@]}"; do
        while IFS= read -r -d '' folder; do
            if [[ -d "$folder" && "$folder" != *"/Downloads/"* ]]; then
                found_folders+=("$folder")
            fi
        done < <(find "$DEFAULT_MEDIA_DIR" -maxdepth 1 -type d -name "$pattern" -print0 2>/dev/null)
    done
    
    if [ ${#found_folders[@]} -gt 0 ]; then
        warn "Found ${#found_folders[@]} potential leftover download folders:"
        for folder in "${found_folders[@]}"; do
            echo "  - ${C_CYAN}$(basename "$folder")${C_RESET}"
        done
        
        confirm "Do you want to remove these folders?"
        
        for folder in "${found_folders[@]}"; do
            info "Removing: ${C_CYAN}$(basename "$folder")${C_RESET}"
            rm -rf "$folder"
        done
        success "Cleaned up ${#found_folders[@]} leftover folders."
    else
        success "No leftover download folders found."
    fi
    
    # Update qBittorrent config
    info "Updating qBittorrent configuration..."
    local qbt_config_files=(
        "/home/$(logname)/.config/qBittorrent/qBittorrent.conf"
        "/home/$(logname)/dotfiles/apps/qbittorrent/qBittorrent.conf"
    )
    
    for config_file in "${qbt_config_files[@]}"; do
        if [ -f "$config_file" ]; then
            info "Updating config: ${C_CYAN}$config_file${C_RESET}"
            
            # Stop qBittorrent if it's running
            if pgrep -f qbittorrent-nox > /dev/null; then
                info "Stopping qBittorrent..."
                pkill -f qbittorrent-nox
                sleep 2
            fi
            
            # Update the config
            sed -i "s|Session\\\\DefaultSavePath=.*|Session\\\\DefaultSavePath=$DEFAULT_MEDIA_DIR/Downloads/complete|" "$config_file"
            sed -i "s|Session\\\\TempPath=.*|Session\\\\TempPath=$DEFAULT_MEDIA_DIR/Downloads/incomplete|" "$config_file"
            
            # Add TempPath if it doesn't exist
            if ! grep -q "Session\\\\TempPath=" "$config_file"; then
                sed -i "/Session\\\\DefaultSavePath=/a Session\\\\TempPath=$DEFAULT_MEDIA_DIR/Downloads/incomplete" "$config_file"
            fi
            
            success "Updated qBittorrent config."
        fi
    done
    
    # Restart qBittorrent
    info "Restarting qBittorrent..."
    if systemctl --user is-enabled qbittorrent-nox.service &>/dev/null; then
        systemctl --user restart qbittorrent-nox.service
    else
        systemctl restart qbittorrent-nox.service 2>/dev/null || true
    fi
    
    success "Download directories setup and cleanup complete!"
}

do_setup_symlinked_configs() {
    info "Setting up Symlinked Configuration Files..."
    
    local dotfiles_dir="/home/$(logname)/dotfiles"
    
    # Create app config directories in dotfiles if they don't exist
    mkdir -p "$dotfiles_dir/apps/sonarr"
    mkdir -p "$dotfiles_dir/apps/radarr"
    mkdir -p "$dotfiles_dir/apps/prowlarr"
    mkdir -p "$dotfiles_dir/apps/qbittorrent"
    
    # Define config mappings: "service_name:source_path:target_path"
    local config_mappings=(
        "sonarr:/var/lib/sonarr/config.xml:$dotfiles_dir/apps/sonarr/config.xml"
        "radarr:/var/lib/radarr/config.xml:$dotfiles_dir/apps/radarr/config.xml"
        "prowlarr:/var/lib/prowlarr/config.xml:$dotfiles_dir/apps/prowlarr/config.xml"
        "qbittorrent:/home/$(logname)/.config/qBittorrent/qBittorrent.conf:$dotfiles_dir/apps/qbittorrent/qBittorrent.conf"
    )
    
    for mapping in "${config_mappings[@]}"; do
        local service_name=$(echo "$mapping" | cut -d':' -f1)
        local source_path=$(echo "$mapping" | cut -d':' -f2)
        local target_path=$(echo "$mapping" | cut -d':' -f3)
        
        info "Processing ${C_CYAN}$service_name${C_RESET} config..."
        
        # Stop the service if it's running
        if systemctl is-active --quiet "$service_name.service" 2>/dev/null; then
            info "Stopping $service_name service..."
            sudo systemctl stop "$service_name.service"
        elif systemctl --user is-active --quiet "$service_name.service" 2>/dev/null; then
            info "Stopping $service_name user service..."
            systemctl --user stop "$service_name.service"
        fi
        
        # If source config exists, copy it to dotfiles
        if [ -f "$source_path" ]; then
            info "Backing up existing config to dotfiles..."
            cp "$source_path" "$target_path"
            
            # Create backup of original
            sudo cp "$source_path" "${source_path}.backup-$(date +%Y%m%d-%H%M%S)"
            
            # Remove original and create symlink
            sudo rm "$source_path"
            
            # Create directory structure if needed
            sudo mkdir -p "$(dirname "$source_path")"
            
            # Create symlink
            sudo ln -sf "$target_path" "$source_path"
            
            # Fix ownership
            if [[ "$service_name" == "qbittorrent" ]]; then
                sudo chown -h "$(logname):$(logname)" "$source_path"
            else
                sudo chown -h "$service_name:$service_name" "$source_path"
            fi
            
            success "Created symlink for $service_name config."
        else
            warn "No existing config found for $service_name at $source_path"
        fi
        
        # Restart the service
        if systemctl list-unit-files | grep -q "$service_name.service"; then
            info "Starting $service_name service..."
            sudo systemctl start "$service_name.service"
        elif systemctl --user list-unit-files | grep -q "$service_name.service"; then
            info "Starting $service_name user service..."
            systemctl --user start "$service_name.service"
        fi
    done
    
    success "Symlinked configuration setup complete!"
    info "All configs are now stored in ${C_CYAN}$dotfiles_dir/apps/${C_RESET}"
    info "You can now manage configurations through git and they will be automatically applied."
}

# --- Main Menu ---
show_menu() {
    clear
    echo -e "${C_CYAN}##################################################${C_RESET}"
    echo -e "${C_CYAN}#     Intelligent Media Server Manager         #${C_RESET}"
    echo -e "${C_CYAN}##################################################${C_RESET}"
    echo
    echo "Please choose an option:"
    echo "  1) Install / Configure Full Media Stack"
    echo "  2) Backup Server Configuration"
    echo "  3) Restore Server Configuration"
    echo "  4) Fix Subtitles for Media Library"
    echo "  5) Check & Fix Media Permissions"
    echo "  6) Setup Download Directories & Fix Leftover Folders"
    echo "  7) Create/Update Symlinked Configs"
    echo "  q) Quit"
    echo
    read -p "Enter selection [1-7 or q]: " choice
    case $choice in
        1) do_install_or_configure ;;
        2) do_backup ;;
        3) do_restore ;;
        4) do_fix_subtitles ;;
        5) do_fix_media_permissions ;;
        6) do_setup_downloads_and_cleanup ;;
        7) do_setup_symlinked_configs ;;
        q|Q) echo "Exiting."; exit 0 ;;
        *) warn "Invalid option. Please try again." ;;
    esac
    echo
    read -p "Press Enter to return to the menu..."
}

# --- Script Entry Point ---
if [[ $EUID -eq 0 ]]; then
  fail "This script should not be run as root. It will ask for sudo password when needed."
fi

while true; do
    show_menu
done
