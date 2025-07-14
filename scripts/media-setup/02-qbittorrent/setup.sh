#!/bin/bash

# #############################################################################
# qBittorrent Setup Script  
# Configures qBittorrent with proper download directories and security settings
# #############################################################################

export SCRIPT_COMPONENT="QBITTORRENT"

# Get script directory and source utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../shared/utils.sh"

# === MAIN SETUP FUNCTION ===
setup_qbittorrent() {
    show_header "qBittorrent" "Download Client Setup"
    
    # Check prerequisites
    check_prerequisites "qbittorrent"
    
    # Check if already completed
    local status=$(get_setup_status "qbittorrent")
    if [[ "$status" == "completed" ]]; then
        info "qBittorrent already configured. Re-running for validation..."
    fi
    
    set_setup_status "qbittorrent" "running"
    
    # Step 1: Install qBittorrent
    info "Step 1: Installing qBittorrent..."
    install_qbittorrent
    
    # Step 2: Setup Download Directories
    info "Step 2: Setting up download directories..."
    setup_download_directories
    
    # Step 3: Configure qBittorrent
    info "Step 3: Configuring qBittorrent..."
    configure_qbittorrent
    
    # Step 4: Setup Service
    info "Step 4: Setting up qBittorrent service..."
    setup_qbittorrent_service
    
    # Step 5: Configure Web UI
    info "Step 5: Configuring Web UI..."
    configure_webui
    
    # Step 6: Validate Setup
    info "Step 6: Validating qBittorrent setup..."
    validate_qbittorrent
    
    # Step 7: Cleanup Existing Download Folders
    info "Step 7: Cleaning up existing download folders..."
    cleanup_download_folders
    
    set_setup_status "qbittorrent" "completed"
    success "qBittorrent setup completed successfully!"
    show_summary "qBittorrent"
}

# === HELPER FUNCTIONS ===

install_qbittorrent() {
    if ! check_package "qbittorrent-nox"; then
        info "Installing qBittorrent..."
        if ! install_packages "qbittorrent-nox"; then
            add_issue "qbittorrent" "Failed to install qbittorrent-nox" "Manually install: yay -S qbittorrent-nox"
            exit 1
        fi
    fi
    success "qBittorrent installed"
}

setup_download_directories() {
    info "Creating qBittorrent download directories..."
    
    # Create the download structure
    mkdir -p "$DOWNLOADS_COMPLETE" "$DOWNLOADS_INCOMPLETE"
    
    # Set proper permissions
    chown -R "$MEDIA_USER:$MEDIA_GROUP" "$DOWNLOADS_ROOT"
    chmod -R 775 "$DOWNLOADS_ROOT"
    
    # Store paths in state
    set_state ".paths.downloads_complete" "$DOWNLOADS_COMPLETE"
    set_state ".paths.downloads_incomplete" "$DOWNLOADS_INCOMPLETE"
    
    success "Download directories created and configured"
}

configure_qbittorrent() {
    local config_dir="/home/$MEDIA_USER/.config/qBittorrent"
    local config_file="$config_dir/qBittorrent.conf"
    local dotfiles_config="$DOTFILES_APPS_DIR/qbittorrent/qBittorrent.conf"
    
    # Ensure config directory exists
    mkdir -p "$config_dir"
    mkdir -p "$DOTFILES_APPS_DIR/qbittorrent"
    
    # Stop qBittorrent if running
    stop_qbittorrent_service
    
    # Create or update configuration
    info "Creating qBittorrent configuration..."
    
    # Find available port
    local default_port=9090
    local available_port=$(find_available_port $default_port)
    if [[ "$available_port" != "$default_port" ]]; then
        warn "Port $default_port in use, using port $available_port"
    fi
    
    # Create comprehensive config
    create_qbittorrent_config "$dotfiles_config" "$available_port"
    
    # Create symlink or copy config
    if [[ -f "$config_file" && ! -L "$config_file" ]]; then
        info "Backing up existing qBittorrent config..."
        cp "$config_file" "$config_file.backup-$(date +%Y%m%d-%H%M%S)"
    fi
    
    # Create symlink to dotfiles
    ln -sf "$dotfiles_config" "$config_file"
    
    # Set ownership
    chown -h "$MEDIA_USER:$MEDIA_USER" "$config_file"
    
    # Store port in state
    set_state ".ports.qbittorrent" "$available_port"
    
    success "qBittorrent configuration created"
}

create_qbittorrent_config() {
    local config_file="$1"
    local port="$2"
    
    cat > "$config_file" << EOF
[Application]
FileLogger\\Age=1
FileLogger\\AgeType=1
FileLogger\\Backup=true
FileLogger\\DeleteOld=true
FileLogger\\Enabled=true
FileLogger\\MaxSizeBytes=66560
FileLogger\\Path=/home/$MEDIA_USER/.local/share/qBittorrent/logs

[BitTorrent]
Session\\DefaultSavePath=$DOWNLOADS_COMPLETE
Session\\TempPath=$DOWNLOADS_INCOMPLETE
Session\\DisableAutoTMMByDefault=false
Session\\DisableAutoTMMTriggers\\CategorySavePathChanged=false
Session\\DisableAutoTMMTriggers\\DefaultSavePathChanged=false
Session\\Encryption=1
Session\\GlobalMaxInactiveSeedingMinutes=15
Session\\GlobalMaxSeedingMinutes=15
Session\\MaxConnections=200
Session\\MaxConnectionsPerTorrent=100
Session\\MaxUploads=4
Session\\MaxUploadsPerTorrent=2
Session\\Port=6881
Session\\QueueingSystemEnabled=false
Session\\ShareLimitAction=Stop
Session\\SubcategoriesEnabled=true

[Core]
AutoDeleteAddedTorrentFile=Never

[LegalNotice]
Accepted=true

[Meta]
MigrationVersion=8

[Network]
Cookies=@Invalid()
PortForwardingEnabled=false

[Preferences]
General\\Locale=en
General\\StatusbarExternalIPDisplayed=true
MailNotification\\req_auth=true
WebUI\\Address=*
WebUI\\AuthSubnetWhitelist=127.0.0.1/32
WebUI\\CSRFProtection=true
WebUI\\ClickjackingProtection=true
WebUI\\LocalHostAuth=false
WebUI\\Password_PBKDF2="@ByteArray(ARQ77eY1NUZaQsuDHbIMCA==:0WMRkYTUWVT9wVvdDtHAjU9b3b7uB8NR1Gfvjgl5pI4=)"
WebUI\\Port=$port
WebUI\\SecureCookie=true
WebUI\\SessionTimeout=3600
WebUI\\UseUPnP=false
WebUI\\Username=admin
EOF
    
    info "Default credentials: admin/password (change after first login)"
}

setup_qbittorrent_service() {
    local service_file="/home/$MEDIA_USER/.config/systemd/user/qbittorrent-nox.service"
    
    # Create user systemd directory
    mkdir -p "/home/$MEDIA_USER/.config/systemd/user"
    
    # Create user service file
    cat > "$service_file" << EOF
[Unit]
Description=qBittorrent-nox service
After=network.target

[Service]
ExecStart=/usr/bin/qbittorrent-nox --webui-port=$(get_state ".ports.qbittorrent")
WorkingDirectory=%h/Downloads
Restart=on-failure
TimeoutStopSec=30
KillMode=process

[Install]
WantedBy=default.target
EOF
    
    # Set permissions
    chown "$MEDIA_USER:$MEDIA_USER" "$service_file"
    
    # Enable and start user service
    systemctl --user daemon-reload
    systemctl --user enable qbittorrent-nox.service
    systemctl --user start qbittorrent-nox.service
    
    # Check if service started successfully
    sleep 3
    if systemctl --user is-active --quiet qbittorrent-nox.service; then
        success "qBittorrent service started successfully"
        set_state ".services.qbittorrent" "running"
    else
        add_issue "qbittorrent" "Service failed to start" "Check logs: systemctl --user status qbittorrent-nox"
        exit 1
    fi
}

stop_qbittorrent_service() {
    info "Stopping qBittorrent service..."
    
    # Stop user service
    systemctl --user stop qbittorrent-nox.service 2>/dev/null || true
    
    # Kill any running processes
    pkill -f qbittorrent-nox 2>/dev/null || true
    
    # Wait for shutdown
    sleep 2
    
    debug "qBittorrent service stopped"
}

configure_webui() {
    local port=$(get_state ".ports.qbittorrent")
    local max_attempts=30
    local attempt=0
    
    info "Waiting for qBittorrent Web UI to be available..."
    
    while [[ $attempt -lt $max_attempts ]]; do
        if curl -s "http://localhost:$port" >/dev/null; then
            success "qBittorrent Web UI is accessible at http://localhost:$port"
            set_state ".urls.qbittorrent" "http://localhost:$port"
            return 0
        fi
        sleep 2
        ((attempt++))
    done
    
    add_issue "qbittorrent" "Web UI not accessible" "Check service status and firewall settings"
    return 1
}

cleanup_download_folders() {
    info "Scanning for leftover download folders to clean up..."
    
    local cleanup_patterns=(
        "*eztv*" "*RARBG*" "*edge2020*" "*x265-*" "*1080p*BluRay*" 
        "*720p*BluRay*" "*HDTV*" "*WEB-DL*" "*WEBRip*" "*YTS*"
        "*TorrentGalaxy*" "*1337x*" "*ExtraTorrent*"
    )
    
    local found_folders=()
    for pattern in "${cleanup_patterns[@]}"; do
        while IFS= read -r -d '' folder; do
            # Skip if it's in our Downloads directory
            if [[ "$folder" != *"/Downloads/"* && -d "$folder" ]]; then
                found_folders+=("$folder")
            fi
        done < <(find "$MEDIA_ROOT" -maxdepth 1 -type d -name "$pattern" -print0 2>/dev/null)
    done
    
    if [[ ${#found_folders[@]} -gt 0 ]]; then
        warn "Found ${#found_folders[@]} potential leftover download folders:"
        for folder in "${found_folders[@]}"; do
            info "  - $(basename "$folder")"
        done
        
        confirm "Remove these leftover download folders?"
        
        for folder in "${found_folders[@]}"; do
            info "Removing: $(basename "$folder")"
            rm -rf "$folder"
        done
        
        success "Cleaned up ${#found_folders[@]} leftover folders"
    else
        success "No leftover download folders found"
    fi
}

validate_qbittorrent() {
    info "Validating qBittorrent setup..."
    
    local validation_errors=0
    
    # Check service status
    if ! systemctl --user is-active --quiet qbittorrent-nox.service; then
        error "qBittorrent service is not running"
        ((validation_errors++))
    fi
    
    # Check configuration file
    local config_file="/home/$MEDIA_USER/.config/qBittorrent/qBittorrent.conf"
    if [[ ! -f "$config_file" ]]; then
        error "qBittorrent config file missing"
        ((validation_errors++))
    fi
    
    # Check download directories
    if [[ ! -d "$DOWNLOADS_COMPLETE" || ! -d "$DOWNLOADS_INCOMPLETE" ]]; then
        error "Download directories missing"
        ((validation_errors++))
    fi
    
    # Check Web UI accessibility
    local port=$(get_state ".ports.qbittorrent")
    if ! curl -s "http://localhost:$port" >/dev/null; then
        error "Web UI not accessible"
        ((validation_errors++))
    fi
    
    # Check permissions
    if [[ ! -w "$DOWNLOADS_ROOT" ]]; then
        error "Cannot write to downloads directory"
        ((validation_errors++))
    fi
    
    if [[ $validation_errors -gt 0 ]]; then
        add_issue "qbittorrent" "Validation failed with $validation_errors errors" "Review the errors above and fix them manually"
        return 1
    fi
    
    success "qBittorrent validation passed"
    return 0
}

# === MAIN EXECUTION ===
main() {
    # Log start
    echo "=== qBittorrent Setup Started at $(date) ===" >> "$LOG_DIR/media-setup.log"
    
    # Run cleanup
    cleanup_temp_files
    
    # Run setup
    setup_qbittorrent
    
    # Show any outstanding issues
    show_issues
    
    local port=$(get_state ".ports.qbittorrent")
    info "qBittorrent setup complete!"
    info "Web UI: http://localhost:$port"
    info "Default credentials: admin/password"
    info "Next: Run 03-prowlarr/setup.sh"
}

# Run main function
main "$@"