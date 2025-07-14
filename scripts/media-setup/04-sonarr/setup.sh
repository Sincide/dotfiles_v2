#!/bin/bash

# #############################################################################
# Sonarr Setup Script
# Configures Sonarr TV show manager with quality profiles and root folders
# #############################################################################

export SCRIPT_COMPONENT="SONARR"

# Get script directory and source utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../shared/utils.sh"

# === MAIN SETUP FUNCTION ===
setup_sonarr() {
    show_header "Sonarr" "TV Show Manager Setup"
    
    # Check prerequisites and dependencies
    check_prerequisites "sonarr"
    check_dependencies "sonarr" "qbittorrent" "prowlarr"
    
    # Check if already completed
    local status=$(get_setup_status "sonarr")
    if [[ "$status" == "completed" ]]; then
        info "Sonarr already configured. Re-running for validation..."
    fi
    
    set_setup_status "sonarr" "running"
    
    # Step 1: Install Sonarr
    info "Step 1: Installing Sonarr..."
    install_sonarr
    
    # Step 2: Configure Sonarr
    info "Step 2: Configuring Sonarr..."
    configure_sonarr
    
    # Step 3: Setup Service
    info "Step 3: Setting up Sonarr service..."
    setup_sonarr_service
    
    # Step 4: Wait for API and Extract Key
    info "Step 4: Extracting API key..."
    extract_api_key
    
    # Step 5: Configure Root Folders
    info "Step 5: Setting up root folders..."
    setup_root_folders
    
    # Step 6: Configure Quality Profiles
    info "Step 6: Setting up quality profiles..."
    setup_quality_profiles
    
    # Step 7: Validate Setup
    info "Step 7: Validating Sonarr setup..."
    validate_sonarr
    
    set_setup_status "sonarr" "completed"
    success "Sonarr setup completed successfully!"
    show_summary "Sonarr"
}

# === HELPER FUNCTIONS ===

install_sonarr() {
    if ! check_package "sonarr"; then
        info "Installing Sonarr..."
        if ! install_packages "sonarr"; then
            add_issue "sonarr" "Failed to install sonarr" "Manually install: yay -S sonarr"
            exit 1
        fi
    fi
    success "Sonarr installed"
}

configure_sonarr() {
    local config_dir="/var/lib/sonarr"
    local config_file="$config_dir/config.xml"
    local dotfiles_config="$DOTFILES_APPS_DIR/sonarr/config.xml"
    
    # Ensure dotfiles directory exists
    mkdir -p "$DOTFILES_APPS_DIR/sonarr"
    
    # Stop Sonarr if running
    stop_sonarr_service
    
    # Find available port
    local default_port=8989
    local available_port=$(find_available_port $default_port)
    if [[ "$available_port" != "$default_port" ]]; then
        warn "Port $default_port in use, using port $available_port"
    fi
    
    # Create initial config if it doesn't exist
    if [[ ! -f "$config_file" ]]; then
        info "Creating initial Sonarr configuration..."
        
        # Ensure sonarr user and directory exist
        sudo mkdir -p "$config_dir"
        
        # Create basic config
        create_sonarr_config "$config_file" "$available_port"
        
        # Set ownership
        sudo chown -R sonarr:sonarr "$config_dir"
    else
        info "Updating existing Sonarr configuration..."
        update_sonarr_port "$config_file" "$available_port"
    fi
    
    # Store port in state
    set_state ".ports.sonarr" "$available_port"
    
    success "Sonarr configuration ready"
}

create_sonarr_config() {
    local config_file="$1"
    local port="$2"
    
    sudo tee "$config_file" > /dev/null << EOF
<Config>
  <LogLevel>info</LogLevel>
  <Port>$port</Port>
  <SslPort>9898</SslPort>
  <EnableSsl>False</EnableSsl>
  <LaunchBrowser>False</LaunchBrowser>
  <ApiKey>$(openssl rand -hex 16)</ApiKey>
  <AuthenticationMethod>None</AuthenticationMethod>
  <AuthenticationRequired>DisabledForLocalAddresses</AuthenticationRequired>
  <Branch>main</Branch>
  <LogLevel>info</LogLevel>
  <SslCertPath></SslCertPath>
  <SslCertPassword></SslCertPassword>
  <UrlBase></UrlBase>
  <InstanceName>Sonarr</InstanceName>
  <UpdateMechanism>External</UpdateMechanism>
</Config>
EOF
    
    info "Initial Sonarr configuration created"
}

update_sonarr_port() {
    local config_file="$1"
    local port="$2"
    
    sudo sed -i "s|<Port>.*</Port>|<Port>$port</Port>|" "$config_file"
    info "Sonarr port updated to $port"
}

setup_sonarr_service() {
    info "Starting Sonarr service..."
    
    if ! enable_service "sonarr"; then
        add_issue "sonarr" "Failed to start Sonarr service" "Check logs: journalctl -u sonarr"
        exit 1
    fi
    
    # Wait for service to be ready
    local port=$(get_state ".ports.sonarr")
    local max_attempts=30
    local attempt=0
    
    info "Waiting for Sonarr to be ready..."
    while [[ $attempt -lt $max_attempts ]]; do
        if curl -s "http://localhost:$port/api/v3/system/status" >/dev/null 2>&1; then
            success "Sonarr is accessible at http://localhost:$port"
            set_state ".urls.sonarr" "http://localhost:$port"
            return 0
        fi
        sleep 2
        ((attempt++))
    done
    
    add_issue "sonarr" "Sonarr not accessible after startup" "Check service status and port conflicts"
    return 1
}

stop_sonarr_service() {
    info "Stopping Sonarr service..."
    sudo systemctl stop sonarr.service 2>/dev/null || true
    sleep 3
    debug "Sonarr service stopped"
}

extract_api_key() {
    local config_file="/var/lib/sonarr/config.xml"
    local max_attempts=10
    local attempt=0
    
    info "Waiting for Sonarr to generate API key..."
    
    while [[ $attempt -lt $max_attempts ]]; do
        if [[ -f "$config_file" ]]; then
            local api_key=$(sudo grep -oP '(?<=<ApiKey>)[^<]+' "$config_file" 2>/dev/null || echo "")
            if [[ -n "$api_key" && "$api_key" != "" ]]; then
                set_state ".api_keys.sonarr" "$api_key"
                success "Sonarr API key extracted: ${api_key:0:8}..."
                return 0
            fi
        fi
        sleep 5
        ((attempt++))
    done
    
    add_issue "sonarr" "Could not extract Sonarr API key" "Check config file: /var/lib/sonarr/config.xml"
    return 1
}

setup_root_folders() {
    local port=$(get_state ".ports.sonarr")
    local api_key=$(get_state ".api_keys.sonarr")
    
    if [[ -z "$api_key" ]]; then
        warn "No API key available, skipping root folder setup"
        return 1
    fi
    
    info "Setting up TV Shows root folder..."
    
    # Ensure TV Shows directory exists
    mkdir -p "$TV_SHOWS_PATH"
    chown "$MEDIA_USER:$MEDIA_GROUP" "$TV_SHOWS_PATH"
    chmod 775 "$TV_SHOWS_PATH"
    
    # Give Sonarr time to fully initialize
    sleep 10
    
    # Add root folder via API
    local root_folder_config="{
        \"path\": \"$TV_SHOWS_PATH\",
        \"accessible\": true,
        \"freeSpace\": 0,
        \"unmappedFolders\": []
    }"
    
    local response=$(curl -s -X POST "http://localhost:$port/api/v3/rootfolder" \
         -H "Content-Type: application/json" \
         -H "X-Api-Key: $api_key" \
         -d "$root_folder_config" 2>/dev/null)
    
    if [[ -n "$response" ]]; then
        success "TV Shows root folder configured"
        set_state ".paths.tv_shows" "$TV_SHOWS_PATH"
    else
        warn "Failed to configure root folder via API (may need manual setup)"
    fi
}

setup_quality_profiles() {
    local port=$(get_state ".ports.sonarr")
    local api_key=$(get_state ".api_keys.sonarr")
    
    if [[ -z "$api_key" ]]; then
        warn "No API key available, skipping quality profile setup"
        return 1
    fi
    
    info "Checking quality profiles..."
    
    # Get existing profiles
    local profiles=$(curl -s "http://localhost:$port/api/v3/qualityprofile" \
         -H "X-Api-Key: $api_key" 2>/dev/null)
    
    if [[ -n "$profiles" ]]; then
        success "Quality profiles available (using defaults)"
        info "You can customize quality profiles in the Sonarr web interface"
    else
        warn "Could not retrieve quality profiles"
    fi
}

validate_sonarr() {
    info "Validating Sonarr setup..."
    
    local validation_errors=0
    
    # Check service status
    if ! systemctl is-active --quiet sonarr.service; then
        error "Sonarr service is not running"
        ((validation_errors++))
    fi
    
    # Check configuration file
    local config_file="/var/lib/sonarr/config.xml"
    if [[ ! -f "$config_file" ]]; then
        error "Sonarr config file missing"
        ((validation_errors++))
    fi
    
    # Check API accessibility
    local port=$(get_state ".ports.sonarr")
    if ! curl -s "http://localhost:$port/api/v3/system/status" >/dev/null 2>&1; then
        error "Sonarr API not accessible"
        ((validation_errors++))
    fi
    
    # Check API key
    local api_key=$(get_state ".api_keys.sonarr")
    if [[ -z "$api_key" ]]; then
        error "Sonarr API key not found"
        ((validation_errors++))
    fi
    
    # Check TV Shows directory
    if [[ ! -d "$TV_SHOWS_PATH" ]]; then
        error "TV Shows directory missing"
        ((validation_errors++))
    fi
    
    if [[ $validation_errors -gt 0 ]]; then
        add_issue "sonarr" "Validation failed with $validation_errors errors" "Review the errors above and fix them manually"
        return 1
    fi
    
    success "Sonarr validation passed"
    return 0
}

# === MAIN EXECUTION ===
main() {
    # Log start
    echo "=== Sonarr Setup Started at $(date) ===" >> "$LOG_DIR/media-setup.log"
    
    # Run cleanup
    cleanup_temp_files
    
    # Run setup
    setup_sonarr
    
    # Show any outstanding issues
    show_issues
    
    local port=$(get_state ".ports.sonarr")
    local api_key=$(get_state ".api_keys.sonarr")
    info "Sonarr setup complete!"
    info "Web UI: http://localhost:$port"
    info "API Key: ${api_key:0:8}... (stored in state file)"
    info "TV Shows Path: $TV_SHOWS_PATH"
    info "Next: Run 05-radarr/setup.sh"
}

# Run main function
main "$@"