#!/bin/bash

# #############################################################################
# Radarr Setup Script
# Configures Radarr movie manager with quality profiles and root folders
# #############################################################################

export SCRIPT_COMPONENT="RADARR"

# Get script directory and source utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../shared/utils.sh"

# === MAIN SETUP FUNCTION ===
setup_radarr() {
    show_header "Radarr" "Movie Manager Setup"
    
    # Check prerequisites and dependencies
    check_prerequisites "radarr"
    check_dependencies "radarr" "qbittorrent" "prowlarr"
    
    # Check if already completed
    local status=$(get_setup_status "radarr")
    if [[ "$status" == "completed" ]]; then
        info "Radarr already configured. Re-running for validation..."
    fi
    
    set_setup_status "radarr" "running"
    
    # Step 1: Install Radarr
    info "Step 1: Installing Radarr..."
    install_radarr
    
    # Step 2: Configure Radarr
    info "Step 2: Configuring Radarr..."
    configure_radarr
    
    # Step 3: Setup Service
    info "Step 3: Setting up Radarr service..."
    setup_radarr_service
    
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
    info "Step 7: Validating Radarr setup..."
    validate_radarr
    
    set_setup_status "radarr" "completed"
    success "Radarr setup completed successfully!"
    show_summary "Radarr"
}

# === HELPER FUNCTIONS ===

install_radarr() {
    if ! check_package "radarr"; then
        info "Installing Radarr..."
        if ! install_packages "radarr"; then
            add_issue "radarr" "Failed to install radarr" "Manually install: yay -S radarr"
            exit 1
        fi
    fi
    success "Radarr installed"
}

configure_radarr() {
    local config_dir="/var/lib/radarr"
    local config_file="$config_dir/config.xml"
    local dotfiles_config="$DOTFILES_APPS_DIR/radarr/config.xml"
    
    # Ensure dotfiles directory exists
    mkdir -p "$DOTFILES_APPS_DIR/radarr"
    
    # Stop Radarr if running
    stop_radarr_service
    
    # Find available port
    local default_port=7878
    local available_port=$(find_available_port $default_port)
    if [[ "$available_port" != "$default_port" ]]; then
        warn "Port $default_port in use, using port $available_port"
    fi
    
    # Create initial config if it doesn't exist
    if [[ ! -f "$config_file" ]]; then
        info "Creating initial Radarr configuration..."
        
        # Ensure radarr user and directory exist
        sudo mkdir -p "$config_dir"
        
        # Create basic config
        create_radarr_config "$config_file" "$available_port"
        
        # Set ownership
        sudo chown -R radarr:radarr "$config_dir"
    else
        info "Updating existing Radarr configuration..."
        update_radarr_port "$config_file" "$available_port"
    fi
    
    # Store port in state
    set_state ".ports.radarr" "$available_port"
    
    success "Radarr configuration ready"
}

create_radarr_config() {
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
  <Branch>master</Branch>
  <LogLevel>info</LogLevel>
  <SslCertPath></SslCertPath>
  <SslCertPassword></SslCertPassword>
  <UrlBase></UrlBase>
  <InstanceName>Radarr</InstanceName>
  <UpdateMechanism>External</UpdateMechanism>
</Config>
EOF
    
    info "Initial Radarr configuration created"
}

update_radarr_port() {
    local config_file="$1"
    local port="$2"
    
    sudo sed -i "s|<Port>.*</Port>|<Port>$port</Port>|" "$config_file"
    info "Radarr port updated to $port"
}

setup_radarr_service() {
    info "Starting Radarr service..."
    
    if ! enable_service "radarr"; then
        add_issue "radarr" "Failed to start Radarr service" "Check logs: journalctl -u radarr"
        exit 1
    fi
    
    # Wait for service to be ready
    local port=$(get_state ".ports.radarr")
    local max_attempts=30
    local attempt=0
    
    info "Waiting for Radarr to be ready..."
    while [[ $attempt -lt $max_attempts ]]; do
        if curl -s "http://localhost:$port/api/v3/system/status" >/dev/null 2>&1; then
            success "Radarr is accessible at http://localhost:$port"
            set_state ".urls.radarr" "http://localhost:$port"
            return 0
        fi
        sleep 2
        ((attempt++))
    done
    
    add_issue "radarr" "Radarr not accessible after startup" "Check service status and port conflicts"
    return 1
}

stop_radarr_service() {
    info "Stopping Radarr service..."
    sudo systemctl stop radarr.service 2>/dev/null || true
    sleep 3
    debug "Radarr service stopped"
}

extract_api_key() {
    local config_file="/var/lib/radarr/config.xml"
    local max_attempts=10
    local attempt=0
    
    info "Waiting for Radarr to generate API key..."
    
    while [[ $attempt -lt $max_attempts ]]; do
        if [[ -f "$config_file" ]]; then
            local api_key=$(sudo grep -oP '(?<=<ApiKey>)[^<]+' "$config_file" 2>/dev/null || echo "")
            if [[ -n "$api_key" && "$api_key" != "" ]]; then
                set_state ".api_keys.radarr" "$api_key"
                success "Radarr API key extracted: ${api_key:0:8}..."
                return 0
            fi
        fi
        sleep 5
        ((attempt++))
    done
    
    add_issue "radarr" "Could not extract Radarr API key" "Check config file: /var/lib/radarr/config.xml"
    return 1
}

setup_root_folders() {
    local port=$(get_state ".ports.radarr")
    local api_key=$(get_state ".api_keys.radarr")
    
    if [[ -z "$api_key" ]]; then
        warn "No API key available, skipping root folder setup"
        return 1
    fi
    
    info "Setting up Movies root folder..."
    
    # Ensure Movies directory exists
    mkdir -p "$MOVIES_PATH"
    chown "$MEDIA_USER:$MEDIA_GROUP" "$MOVIES_PATH"
    chmod 775 "$MOVIES_PATH"
    
    # Give Radarr time to fully initialize
    sleep 10
    
    # Add root folder via API
    local root_folder_config="{
        \"path\": \"$MOVIES_PATH\",
        \"accessible\": true,
        \"freeSpace\": 0,
        \"unmappedFolders\": []
    }"
    
    local response=$(curl -s -X POST "http://localhost:$port/api/v3/rootfolder" \
         -H "Content-Type: application/json" \
         -H "X-Api-Key: $api_key" \
         -d "$root_folder_config" 2>/dev/null)
    
    if [[ -n "$response" ]]; then
        success "Movies root folder configured"
        set_state ".paths.movies" "$MOVIES_PATH"
    else
        warn "Failed to configure root folder via API (may need manual setup)"
    fi
}

setup_quality_profiles() {
    local port=$(get_state ".ports.radarr")
    local api_key=$(get_state ".api_keys.radarr")
    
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
        info "You can customize quality profiles in the Radarr web interface"
    else
        warn "Could not retrieve quality profiles"
    fi
}

validate_radarr() {
    info "Validating Radarr setup..."
    
    local validation_errors=0
    
    # Check service status
    if ! systemctl is-active --quiet radarr.service; then
        error "Radarr service is not running"
        ((validation_errors++))
    fi
    
    # Check configuration file
    local config_file="/var/lib/radarr/config.xml"
    if [[ ! -f "$config_file" ]]; then
        error "Radarr config file missing"
        ((validation_errors++))
    fi
    
    # Check API accessibility
    local port=$(get_state ".ports.radarr")
    if ! curl -s "http://localhost:$port/api/v3/system/status" >/dev/null 2>&1; then
        error "Radarr API not accessible"
        ((validation_errors++))
    fi
    
    # Check API key
    local api_key=$(get_state ".api_keys.radarr")
    if [[ -z "$api_key" ]]; then
        error "Radarr API key not found"
        ((validation_errors++))
    fi
    
    # Check Movies directory
    if [[ ! -d "$MOVIES_PATH" ]]; then
        error "Movies directory missing"
        ((validation_errors++))
    fi
    
    if [[ $validation_errors -gt 0 ]]; then
        add_issue "radarr" "Validation failed with $validation_errors errors" "Review the errors above and fix them manually"
        return 1
    fi
    
    success "Radarr validation passed"
    return 0
}

# === MAIN EXECUTION ===
main() {
    # Log start
    echo "=== Radarr Setup Started at $(date) ===" >> "$LOG_DIR/media-setup.log"
    
    # Run cleanup
    cleanup_temp_files
    
    # Run setup
    setup_radarr
    
    # Show any outstanding issues
    show_issues
    
    local port=$(get_state ".ports.radarr")
    local api_key=$(get_state ".api_keys.radarr")
    info "Radarr setup complete!"
    info "Web UI: http://localhost:$port"
    info "API Key: ${api_key:0:8}... (stored in state file)"
    info "Movies Path: $MOVIES_PATH"
    info "Next: Run 06-bazarr/setup.sh"
}

# Run main function
main "$@"