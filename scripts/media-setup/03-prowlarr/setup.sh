#!/bin/bash

# #############################################################################
# Prowlarr Setup Script
# Configures Prowlarr indexer manager for torrent search coordination
# #############################################################################

export SCRIPT_COMPONENT="PROWLARR"

# Get script directory and source utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../shared/utils.sh"

# === MAIN SETUP FUNCTION ===
setup_prowlarr() {
    show_header "Prowlarr" "Indexer Manager Setup"
    
    # Check prerequisites and dependencies
    check_prerequisites "prowlarr"
    check_dependencies "prowlarr" "qbittorrent"
    
    # Check if already completed
    local status=$(get_setup_status "prowlarr")
    if [[ "$status" == "completed" ]]; then
        info "Prowlarr already configured. Re-running for validation..."
    fi
    
    set_setup_status "prowlarr" "running"
    
    # Step 1: Install Prowlarr
    info "Step 1: Installing Prowlarr..."
    install_prowlarr
    
    # Step 2: Configure Prowlarr
    info "Step 2: Configuring Prowlarr..."
    configure_prowlarr
    
    # Step 3: Setup Service
    info "Step 3: Setting up Prowlarr service..."
    setup_prowlarr_service
    
    # Step 4: Wait for API and Extract Key
    info "Step 4: Extracting API key..."
    extract_api_key
    
    # Step 5: Setup Default Indexers
    info "Step 5: Setting up default indexers..."
    setup_default_indexers
    
    # Step 6: Validate Setup
    info "Step 6: Validating Prowlarr setup..."
    validate_prowlarr
    
    set_setup_status "prowlarr" "completed"
    success "Prowlarr setup completed successfully!"
    show_summary "Prowlarr"
}

# === HELPER FUNCTIONS ===

install_prowlarr() {
    if ! check_package "prowlarr"; then
        info "Installing Prowlarr..."
        if ! install_packages "prowlarr"; then
            add_issue "prowlarr" "Failed to install prowlarr" "Manually install: yay -S prowlarr"
            exit 1
        fi
    fi
    success "Prowlarr installed"
}

configure_prowlarr() {
    local config_dir="/var/lib/prowlarr"
    local config_file="$config_dir/config.xml"
    local dotfiles_config="$DOTFILES_APPS_DIR/prowlarr/config.xml"
    
    # Ensure dotfiles directory exists
    mkdir -p "$DOTFILES_APPS_DIR/prowlarr"
    
    # Stop Prowlarr if running
    stop_prowlarr_service
    
    # Find available port
    local default_port=9696
    local available_port=$(find_available_port $default_port)
    if [[ "$available_port" != "$default_port" ]]; then
        warn "Port $default_port in use, using port $available_port"
    fi
    
    # Create initial config if it doesn't exist
    if [[ ! -f "$config_file" ]]; then
        info "Creating initial Prowlarr configuration..."
        
        # Ensure prowlarr user and directory exist
        sudo mkdir -p "$config_dir"
        
        # Create basic config
        create_prowlarr_config "$config_file" "$available_port"
        
        # Set ownership
        sudo chown -R prowlarr:prowlarr "$config_dir"
    else
        info "Updating existing Prowlarr configuration..."
        update_prowlarr_port "$config_file" "$available_port"
    fi
    
    # Store port in state
    set_state ".ports.prowlarr" "$available_port"
    
    success "Prowlarr configuration ready"
}

create_prowlarr_config() {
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
  <InstanceName>Prowlarr</InstanceName>
  <UpdateMechanism>External</UpdateMechanism>
</Config>
EOF
    
    info "Initial Prowlarr configuration created"
}

update_prowlarr_port() {
    local config_file="$1"
    local port="$2"
    
    sudo sed -i "s|<Port>.*</Port>|<Port>$port</Port>|" "$config_file"
    info "Prowlarr port updated to $port"
}

setup_prowlarr_service() {
    info "Starting Prowlarr service..."
    
    if ! enable_service "prowlarr"; then
        add_issue "prowlarr" "Failed to start Prowlarr service" "Check logs: journalctl -u prowlarr"
        exit 1
    fi
    
    # Wait for service to be ready
    local port=$(get_state ".ports.prowlarr")
    local max_attempts=30
    local attempt=0
    
    info "Waiting for Prowlarr to be ready..."
    while [[ $attempt -lt $max_attempts ]]; do
        if curl -s "http://localhost:$port" >/dev/null; then
            success "Prowlarr is accessible at http://localhost:$port"
            set_state ".urls.prowlarr" "http://localhost:$port"
            return 0
        fi
        sleep 2
        ((attempt++))
    done
    
    add_issue "prowlarr" "Prowlarr not accessible after startup" "Check service status and port conflicts"
    return 1
}

stop_prowlarr_service() {
    info "Stopping Prowlarr service..."
    sudo systemctl stop prowlarr.service 2>/dev/null || true
    sleep 3
    debug "Prowlarr service stopped"
}

extract_api_key() {
    local config_file="/var/lib/prowlarr/config.xml"
    local max_attempts=10
    local attempt=0
    
    info "Waiting for Prowlarr to generate API key..."
    
    while [[ $attempt -lt $max_attempts ]]; do
        if [[ -f "$config_file" ]]; then
            local api_key=$(sudo grep -oP '(?<=<ApiKey>)[^<]+' "$config_file" 2>/dev/null || echo "")
            if [[ -n "$api_key" && "$api_key" != "" ]]; then
                set_state ".api_keys.prowlarr" "$api_key"
                success "Prowlarr API key extracted: ${api_key:0:8}..."
                return 0
            fi
        fi
        sleep 5
        ((attempt++))
    done
    
    add_issue "prowlarr" "Could not extract Prowlarr API key" "Check config file: /var/lib/prowlarr/config.xml"
    return 1
}

setup_default_indexers() {
    local port=$(get_state ".ports.prowlarr")
    local api_key=$(get_state ".api_keys.prowlarr")
    
    if [[ -z "$api_key" ]]; then
        warn "No API key available, skipping indexer setup"
        return 1
    fi
    
    info "Setting up default public indexers..."
    
    # Give Prowlarr time to fully initialize
    sleep 10
    
    # Try to add some common public indexers via API
    add_indexer_1337x "$port" "$api_key"
    add_indexer_rarbg "$port" "$api_key"
    
    success "Default indexers setup attempted"
}

add_indexer_1337x() {
    local port="$1"
    local api_key="$2"
    
    info "Adding 1337x indexer..."
    
    local indexer_config='{
        "enable": true,
        "name": "1337x",
        "implementation": "Torznab",
        "implementationName": "Torznab",
        "infoLink": "https://1337x.to/",
        "tags": [],
        "fields": [
            {"name": "baseUrl", "value": "https://1337x.to/"},
            {"name": "apiPath", "value": "/api"},
            {"name": "categories", "value": [5000,5030,5040]},
            {"name": "animeCategories", "value": []},
            {"name": "removeYear", "value": false}
        ]
    }'
    
    curl -s -X POST "http://localhost:$port/api/v1/indexer" \
         -H "Content-Type: application/json" \
         -H "X-Api-Key: $api_key" \
         -d "$indexer_config" >/dev/null || warn "Failed to add 1337x indexer via API"
}

add_indexer_rarbg() {
    local port="$1"
    local api_key="$2"
    
    info "Adding RARBG indexer..."
    
    # Note: RARBG is often down, this is just an example
    warn "RARBG indexer may not be available (service often offline)"
}

validate_prowlarr() {
    info "Validating Prowlarr setup..."
    
    local validation_errors=0
    
    # Check service status
    if ! systemctl is-active --quiet prowlarr.service; then
        error "Prowlarr service is not running"
        ((validation_errors++))
    fi
    
    # Check configuration file
    local config_file="/var/lib/prowlarr/config.xml"
    if [[ ! -f "$config_file" ]]; then
        error "Prowlarr config file missing"
        ((validation_errors++))
    fi
    
    # Check API accessibility
    local port=$(get_state ".ports.prowlarr")
    if ! curl -s "http://localhost:$port/api/v1/health" >/dev/null; then
        error "Prowlarr API not accessible"
        ((validation_errors++))
    fi
    
    # Check API key
    local api_key=$(get_state ".api_keys.prowlarr")
    if [[ -z "$api_key" ]]; then
        error "Prowlarr API key not found"
        ((validation_errors++))
    fi
    
    if [[ $validation_errors -gt 0 ]]; then
        add_issue "prowlarr" "Validation failed with $validation_errors errors" "Review the errors above and fix them manually"
        return 1
    fi
    
    success "Prowlarr validation passed"
    return 0
}

# === MAIN EXECUTION ===
main() {
    # Log start
    echo "=== Prowlarr Setup Started at $(date) ===" >> "$LOG_DIR/media-setup.log"
    
    # Run cleanup
    cleanup_temp_files
    
    # Run setup
    setup_prowlarr
    
    # Show any outstanding issues
    show_issues
    
    local port=$(get_state ".ports.prowlarr")
    local api_key=$(get_state ".api_keys.prowlarr")
    info "Prowlarr setup complete!"
    info "Web UI: http://localhost:$port"
    info "API Key: ${api_key:0:8}... (stored in state file)"
    info "Next: Run 04-sonarr/setup.sh"
}

# Run main function
main "$@"