#!/bin/bash

# #############################################################################
# Bazarr Setup Script
# Configures Bazarr subtitle manager with language preferences and providers
# #############################################################################

export SCRIPT_COMPONENT="BAZARR"

# Get script directory and source utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../shared/utils.sh"

# === MAIN SETUP FUNCTION ===
setup_bazarr() {
    show_header "Bazarr" "Subtitle Manager Setup"
    
    # Check prerequisites and dependencies
    check_prerequisites "bazarr"
    check_dependencies "bazarr" "sonarr" "radarr"
    
    # Check if already completed
    local status=$(get_setup_status "bazarr")
    if [[ "$status" == "completed" ]]; then
        info "Bazarr already configured. Re-running for validation..."
    fi
    
    set_setup_status "bazarr" "running"
    
    # Step 1: Install Bazarr
    info "Step 1: Installing Bazarr..."
    install_bazarr
    
    # Step 2: Configure Bazarr
    info "Step 2: Configuring Bazarr..."
    configure_bazarr
    
    # Step 3: Setup Service
    info "Step 3: Setting up Bazarr service..."
    setup_bazarr_service
    
    # Step 4: Wait for API and Extract Key
    info "Step 4: Extracting API key..."
    extract_api_key
    
    # Step 5: Configure Language Settings
    info "Step 5: Setting up language preferences..."
    setup_language_settings
    
    # Step 6: Configure Subtitle Providers
    info "Step 6: Setting up subtitle providers..."
    setup_subtitle_providers
    
    # Step 7: Validate Setup
    info "Step 7: Validating Bazarr setup..."
    validate_bazarr
    
    set_setup_status "bazarr" "completed"
    success "Bazarr setup completed successfully!"
    show_summary "Bazarr"
}

# === HELPER FUNCTIONS ===

install_bazarr() {
    if ! check_package "bazarr"; then
        info "Installing Bazarr..."
        if ! install_packages "bazarr"; then
            add_issue "bazarr" "Failed to install bazarr" "Manually install: yay -S bazarr"
            exit 1
        fi
    fi
    success "Bazarr installed"
}

configure_bazarr() {
    local config_dir="/var/lib/bazarr/config"
    local config_file="$config_dir/config.ini"
    local dotfiles_config="$DOTFILES_APPS_DIR/bazarr/config.ini"
    
    # Ensure dotfiles directory exists
    mkdir -p "$DOTFILES_APPS_DIR/bazarr"
    
    # Stop Bazarr if running
    stop_bazarr_service
    
    # Find available port
    local default_port=6767
    local available_port=$(find_available_port $default_port)
    if [[ "$available_port" != "$default_port" ]]; then
        warn "Port $default_port in use, using port $available_port"
    fi
    
    # Ensure bazarr user and directory exist
    sudo mkdir -p "$config_dir"
    
    # Create initial config if it doesn't exist
    if [[ ! -f "$config_file" ]]; then
        info "Creating initial Bazarr configuration..."
        create_bazarr_config "$config_file" "$available_port"
        sudo chown -R bazarr:bazarr "/var/lib/bazarr"
    else
        info "Updating existing Bazarr configuration..."
        update_bazarr_port "$config_file" "$available_port"
    fi
    
    # Store port in state
    set_state ".ports.bazarr" "$available_port"
    
    success "Bazarr configuration ready"
}

create_bazarr_config() {
    local config_file="$1"
    local port="$2"
    
    sudo tee "$config_file" > /dev/null << EOF
[general]
ip = 0.0.0.0
port = $port
base_url = 
path_mappings = []
log_level = INFO
branch = master
auto_update = False
single_language = False
minimum_score_movie = 70
minimum_score_series = 70
use_postprocessing = False
postprocessing_cmd = 
use_sonarr = True
use_radarr = True
enabled_providers = []
enabled_integrations = []
serie_default_enabled = False
serie_default_language = []
serie_default_hi = False
serie_default_forced = False
movie_default_enabled = False
movie_default_language = []
movie_default_hi = False
movie_default_forced = False

[auth]
type = None
username = 
password = 

[sonarr]
ip = 127.0.0.1
port = $(get_state ".ports.sonarr")
base_url = 
ssl = False
apikey = $(get_state ".api_keys.sonarr")
full_update = Daily
only_monitored = False
series_sync = 60

[radarr]
ip = 127.0.0.1
port = $(get_state ".ports.radarr")
base_url = 
ssl = False
apikey = $(get_state ".api_keys.radarr")
full_update = Daily
only_monitored = False
movies_sync = 60

[proxy]
type = None
url = 
port = 
username = 
password = 
exclude = localhost,127.0.0.1

[binaries]
python = python
ffprobe = ffprobe
EOF
    
    info "Initial Bazarr configuration created"
}

update_bazarr_port() {
    local config_file="$1"
    local port="$2"
    
    sudo sed -i "s|^port = .*|port = $port|" "$config_file"
    info "Bazarr port updated to $port"
}

setup_bazarr_service() {
    info "Starting Bazarr service..."
    
    if ! enable_service "bazarr"; then
        add_issue "bazarr" "Failed to start Bazarr service" "Check logs: journalctl -u bazarr"
        exit 1
    fi
    
    # Wait for service to be ready
    local port=$(get_state ".ports.bazarr")
    local max_attempts=30
    local attempt=0
    
    info "Waiting for Bazarr to be ready..."
    while [[ $attempt -lt $max_attempts ]]; do
        if curl -s "http://localhost:$port" >/dev/null 2>&1; then
            success "Bazarr is accessible at http://localhost:$port"
            set_state ".urls.bazarr" "http://localhost:$port"
            return 0
        fi
        sleep 2
        ((attempt++))
    done
    
    add_issue "bazarr" "Bazarr not accessible after startup" "Check service status and port conflicts"
    return 1
}

stop_bazarr_service() {
    info "Stopping Bazarr service..."
    sudo systemctl stop bazarr.service 2>/dev/null || true
    sleep 3
    debug "Bazarr service stopped"
}

extract_api_key() {
    local port=$(get_state ".ports.bazarr")
    local max_attempts=10
    local attempt=0
    
    info "Waiting for Bazarr to generate API key..."
    
    # Bazarr typically generates its API key automatically after first startup
    while [[ $attempt -lt $max_attempts ]]; do
        # Try to get the API key from the settings endpoint
        local response=$(curl -s "http://localhost:$port/api/system/settings" 2>/dev/null || echo "")
        
        if [[ -n "$response" ]]; then
            # For now, we'll note that Bazarr is ready
            # API key extraction from Bazarr is more complex and may require web interface setup
            success "Bazarr is responding (API key setup may require web interface)"
            set_state ".api_keys.bazarr" "setup_required"
            return 0
        fi
        
        sleep 5
        ((attempt++))
    done
    
    warn "Bazarr API key setup may require manual configuration via web interface"
    set_state ".api_keys.bazarr" "manual_setup"
    return 0
}

setup_language_settings() {
    local port=$(get_state ".ports.bazarr")
    
    info "Setting up default language preferences..."
    
    # Bazarr language and provider setup is typically done through the web interface
    # We'll provide guidance for manual setup
    info "Language preferences can be configured in the Bazarr web interface:"
    info "  1. Go to Settings → Languages"
    info "  2. Add 'English' as a language"
    info "  3. Configure series and movie defaults"
    
    success "Language setup guidance provided"
}

setup_subtitle_providers() {
    local port=$(get_state ".ports.bazarr")
    
    info "Setting up subtitle providers..."
    
    # Provider setup in Bazarr typically requires API keys and manual configuration
    info "Subtitle providers can be configured in the Bazarr web interface:"
    info "  1. Go to Settings → Providers"
    info "  2. Enable OpenSubtitles, Subscene, etc."
    info "  3. Configure any required API keys"
    info "  4. Set provider priorities"
    
    success "Provider setup guidance provided"
}

validate_bazarr() {
    info "Validating Bazarr setup..."
    
    local validation_errors=0
    
    # Check service status
    if ! systemctl is-active --quiet bazarr.service; then
        error "Bazarr service is not running"
        ((validation_errors++))
    fi
    
    # Check configuration file
    local config_file="/var/lib/bazarr/config/config.ini"
    if [[ ! -f "$config_file" ]]; then
        error "Bazarr config file missing"
        ((validation_errors++))
    fi
    
    # Check web interface accessibility
    local port=$(get_state ".ports.bazarr")
    if ! curl -s "http://localhost:$port" >/dev/null 2>&1; then
        error "Bazarr web interface not accessible"
        ((validation_errors++))
    fi
    
    # Check Sonarr/Radarr API keys are available
    local sonarr_key=$(get_state ".api_keys.sonarr")
    local radarr_key=$(get_state ".api_keys.radarr")
    
    if [[ -z "$sonarr_key" || -z "$radarr_key" ]]; then
        warn "Sonarr or Radarr API keys missing - integration may need manual setup"
    fi
    
    if [[ $validation_errors -gt 0 ]]; then
        add_issue "bazarr" "Validation failed with $validation_errors errors" "Review the errors above and fix them manually"
        return 1
    fi
    
    success "Bazarr validation passed"
    return 0
}

# === MAIN EXECUTION ===
main() {
    # Log start
    echo "=== Bazarr Setup Started at $(date) ===" >> "$LOG_DIR/media-setup.log"
    
    # Run cleanup
    cleanup_temp_files
    
    # Run setup
    setup_bazarr
    
    # Show any outstanding issues
    show_issues
    
    local port=$(get_state ".ports.bazarr")
    info "Bazarr setup complete!"
    info "Web UI: http://localhost:$port"
    info "Note: Complete setup requires manual configuration via web interface"
    info "Next steps:"
    info "  1. Access Bazarr web interface"
    info "  2. Configure languages and providers"
    info "  3. Verify Sonarr/Radarr connections"
    info "Next: Run 07-emby/setup.sh"
}

# Run main function
main "$@"