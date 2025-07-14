#!/bin/bash

# #############################################################################
# Emby Setup Script
# Configures Emby media server with libraries and basic settings
# #############################################################################

export SCRIPT_COMPONENT="EMBY"

# Get script directory and source utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../shared/utils.sh"

# === MAIN SETUP FUNCTION ===
setup_emby() {
    show_header "Emby" "Media Server Setup"
    
    # Check prerequisites
    check_prerequisites "emby"
    
    # Check if already completed
    local status=$(get_setup_status "emby")
    if [[ "$status" == "completed" ]]; then
        info "Emby already configured. Re-running for validation..."
    fi
    
    set_setup_status "emby" "running"
    
    # Step 1: Install Emby
    info "Step 1: Installing Emby..."
    install_emby
    
    # Step 2: Configure Emby
    info "Step 2: Configuring Emby..."
    configure_emby
    
    # Step 3: Setup Service
    info "Step 3: Setting up Emby service..."
    setup_emby_service
    
    # Step 4: Setup Media Libraries
    info "Step 4: Preparing media libraries..."
    setup_media_libraries
    
    # Step 5: Configure Hardware Acceleration (if available)
    info "Step 5: Checking hardware acceleration..."
    setup_hardware_acceleration
    
    # Step 6: Validate Setup
    info "Step 6: Validating Emby setup..."
    validate_emby
    
    set_setup_status "emby" "completed"
    success "Emby setup completed successfully!"
    show_summary "Emby"
}

# === HELPER FUNCTIONS ===

install_emby() {
    if ! check_package "emby-server"; then
        info "Installing Emby Server..."
        if ! install_packages "emby-server"; then
            add_issue "emby" "Failed to install emby-server" "Manually install: yay -S emby-server"
            exit 1
        fi
    fi
    success "Emby Server installed"
}

configure_emby() {
    local config_dir="/var/lib/emby"
    local dotfiles_config="$DOTFILES_APPS_DIR/emby"
    
    # Ensure dotfiles directory exists
    mkdir -p "$dotfiles_config"
    
    # Stop Emby if running
    stop_emby_service
    
    # Find available port
    local default_port=8096
    local available_port=$(find_available_port $default_port)
    if [[ "$available_port" != "$default_port" ]]; then
        warn "Port $default_port in use, using port $available_port"
    fi
    
    # Ensure emby user and directory exist
    sudo mkdir -p "$config_dir"
    
    # Set proper ownership and permissions
    sudo chown -R emby:emby "$config_dir"
    
    # Add emby user to media group for file access
    sudo usermod -aG "$MEDIA_GROUP" emby
    
    # Store port in state
    set_state ".ports.emby" "$available_port"
    
    success "Emby configuration directory prepared"
}

setup_emby_service() {
    info "Starting Emby service..."
    
    if ! enable_service "emby-server"; then
        add_issue "emby" "Failed to start Emby service" "Check logs: journalctl -u emby-server"
        exit 1
    fi
    
    # Wait for service to be ready
    local port=$(get_state ".ports.emby")
    local max_attempts=60  # Emby can take longer to start
    local attempt=0
    
    info "Waiting for Emby to be ready (this may take a minute)..."
    while [[ $attempt -lt $max_attempts ]]; do
        if curl -s "http://localhost:$port" >/dev/null 2>&1; then
            success "Emby is accessible at http://localhost:$port"
            set_state ".urls.emby" "http://localhost:$port"
            return 0
        fi
        sleep 2
        ((attempt++))
    done
    
    add_issue "emby" "Emby not accessible after startup" "Check service status and port conflicts"
    return 1
}

stop_emby_service() {
    info "Stopping Emby service..."
    sudo systemctl stop emby-server.service 2>/dev/null || true
    sleep 5
    debug "Emby service stopped"
}

setup_media_libraries() {
    info "Preparing media library directories..."
    
    # Ensure media directories exist with proper permissions
    local media_dirs=("$TV_SHOWS_PATH" "$MOVIES_PATH")
    
    for dir in "${media_dirs[@]}"; do
        if [[ ! -d "$dir" ]]; then
            mkdir -p "$dir"
            info "Created directory: $dir"
        fi
        
        # Set ownership and permissions
        chown "$MEDIA_USER:$MEDIA_GROUP" "$dir"
        chmod 775 "$dir"
    done
    
    # Store library paths in state
    set_state ".paths.tv_shows" "$TV_SHOWS_PATH"
    set_state ".paths.movies" "$MOVIES_PATH"
    
    success "Media library directories configured"
    
    info "Library setup guidance:"
    info "  1. Access Emby web interface to complete initial setup wizard"
    info "  2. Create TV Shows library pointing to: $TV_SHOWS_PATH"
    info "  3. Create Movies library pointing to: $MOVIES_PATH"
    info "  4. Configure metadata providers and other preferences"
}

setup_hardware_acceleration() {
    info "Checking for hardware acceleration capabilities..."
    
    # Check for Intel Quick Sync (common on Intel systems)
    if lspci | grep -i "intel.*graphics" >/dev/null; then
        info "Intel graphics detected - Intel Quick Sync may be available"
        
        # Check for Intel GPU device
        if [[ -e /dev/dri/renderD128 ]]; then
            info "Intel GPU render device found at /dev/dri/renderD128"
            
            # Add emby user to video group for hardware access
            sudo usermod -aG video emby
            success "Added emby user to video group for hardware acceleration"
            
            info "Hardware acceleration setup:"
            info "  1. In Emby web interface, go to Dashboard → Playback"
            info "  2. Enable 'Hardware accelerated video decoding'"
            info "  3. Select 'Intel Quick Sync Video' if available"
        else
            info "Intel graphics present but render device not found"
        fi
    elif lspci | grep -i "amd.*graphics\|radeon" >/dev/null; then
        info "AMD graphics detected - VAAPI may be available"
        
        # Check for AMD GPU device
        if [[ -e /dev/dri/renderD128 ]]; then
            sudo usermod -aG video emby
            success "Added emby user to video group for AMD hardware acceleration"
            
            info "Hardware acceleration setup:"
            info "  1. In Emby web interface, go to Dashboard → Playback"
            info "  2. Enable 'Hardware accelerated video decoding'"
            info "  3. Select 'VAAPI' if available"
        fi
    elif lspci | grep -i nvidia >/dev/null; then
        info "NVIDIA graphics detected"
        
        # Check if nvidia-docker or similar is available
        if command -v nvidia-smi >/dev/null; then
            info "NVIDIA drivers detected"
            info "Hardware acceleration may require additional setup for NVENC/NVDEC"
        fi
    else
        info "No common GPU hardware detected - software encoding will be used"
    fi
    
    success "Hardware acceleration check completed"
}

validate_emby() {
    info "Validating Emby setup..."
    
    local validation_errors=0
    
    # Check service status
    if ! systemctl is-active --quiet emby-server.service; then
        error "Emby service is not running"
        ((validation_errors++))
    fi
    
    # Check configuration directory
    local config_dir="/var/lib/emby"
    if [[ ! -d "$config_dir" ]]; then
        error "Emby config directory missing"
        ((validation_errors++))
    fi
    
    # Check web interface accessibility
    local port=$(get_state ".ports.emby")
    if ! curl -s "http://localhost:$port" >/dev/null 2>&1; then
        error "Emby web interface not accessible"
        ((validation_errors++))
    fi
    
    # Check media directories
    if [[ ! -d "$TV_SHOWS_PATH" || ! -d "$MOVIES_PATH" ]]; then
        error "Media directories missing"
        ((validation_errors++))
    fi
    
    # Check permissions on media directories
    if [[ ! -w "$TV_SHOWS_PATH" || ! -w "$MOVIES_PATH" ]]; then
        error "Cannot write to media directories"
        ((validation_errors++))
    fi
    
    # Check if emby user is in media group
    if ! groups emby | grep -q "\b$MEDIA_GROUP\b"; then
        warn "Emby user not in media group - may have permission issues"
    fi
    
    if [[ $validation_errors -gt 0 ]]; then
        add_issue "emby" "Validation failed with $validation_errors errors" "Review the errors above and fix them manually"
        return 1
    fi
    
    success "Emby validation passed"
    return 0
}

# === MAIN EXECUTION ===
main() {
    # Log start
    echo "=== Emby Setup Started at $(date) ===" >> "$LOG_DIR/media-setup.log"
    
    # Run cleanup
    cleanup_temp_files
    
    # Run setup
    setup_emby
    
    # Show any outstanding issues
    show_issues
    
    local port=$(get_state ".ports.emby")
    info "Emby setup complete!"
    info "Web UI: http://localhost:$port"
    info "Complete the initial setup wizard to:"
    info "  1. Create admin user account"
    info "  2. Add media libraries:"
    info "     - TV Shows: $TV_SHOWS_PATH"
    info "     - Movies: $MOVIES_PATH"
    info "  3. Configure metadata providers"
    info "  4. Set up hardware acceleration (if available)"
    info "Next: Run 08-integration/setup.sh"
}

# Run main function
main "$@"