#!/bin/bash

# #############################################################################
# Integration Setup Script
# Connects all services together with API integrations and automated workflows
# #############################################################################

export SCRIPT_COMPONENT="INTEGRATION"

# Get script directory and source utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../shared/utils.sh"

# === MAIN SETUP FUNCTION ===
setup_integration() {
    show_header "Integration" "Service Connection and Automation Setup"
    
    # Check prerequisites and dependencies
    check_prerequisites "integration"
    check_dependencies "integration" "qbittorrent" "prowlarr" "sonarr" "radarr" "bazarr" "emby"
    
    # Check if already completed
    local status=$(get_setup_status "integration")
    if [[ "$status" == "completed" ]]; then
        info "Integration already configured. Re-running for validation..."
    fi
    
    set_setup_status "integration" "running"
    
    # Step 1: Validate All Services
    info "Step 1: Validating all services are running..."
    validate_all_services
    
    # Step 2: Connect Prowlarr to Sonarr/Radarr
    info "Step 2: Connecting Prowlarr to Sonarr and Radarr..."
    connect_prowlarr_to_arr_services
    
    # Step 3: Connect Sonarr/Radarr to qBittorrent
    info "Step 3: Connecting Sonarr and Radarr to qBittorrent..."
    connect_arr_to_qbittorrent
    
    # Step 4: Connect Bazarr to Sonarr/Radarr
    info "Step 4: Setting up Bazarr integration..."
    connect_bazarr_to_arr_services
    
    # Step 5: Setup Emby Connections
    info "Step 5: Setting up Emby notifications..."
    setup_emby_notifications
    
    # Step 6: Final System Test
    info "Step 6: Performing final system validation..."
    final_system_test
    
    set_setup_status "integration" "completed"
    success "Integration setup completed successfully!"
    show_final_integration_summary
}

# === HELPER FUNCTIONS ===

validate_all_services() {
    info "Checking all required services..."
    
    local required_services=("qbittorrent" "prowlarr" "sonarr" "radarr" "bazarr" "emby")
    local failed_services=()
    
    for service in "${required_services[@]}"; do
        local port=$(get_state ".ports.$service")
        local url="http://localhost:$port"
        
        if [[ "$service" == "qbittorrent" ]]; then
            # qBittorrent runs as user service
            if ! systemctl --user is-active --quiet qbittorrent-nox.service; then
                failed_services+=("$service (user service not running)")
            elif ! curl -s "$url" >/dev/null 2>&1; then
                failed_services+=("$service (not accessible on port $port)")
            fi
        elif [[ "$service" == "emby" ]]; then
            # Check emby-server service
            if ! systemctl is-active --quiet emby-server.service; then
                failed_services+=("$service (service not running)")
            elif ! curl -s "$url" >/dev/null 2>&1; then
                failed_services+=("$service (not accessible on port $port)")
            fi
        else
            # Check standard services
            if ! systemctl is-active --quiet "$service.service"; then
                failed_services+=("$service (service not running)")
            elif ! curl -s "$url" >/dev/null 2>&1; then
                failed_services+=("$service (not accessible on port $port)")
            fi
        fi
    done
    
    if [[ ${#failed_services[@]} -gt 0 ]]; then
        error "Some services are not ready:"
        for service in "${failed_services[@]}"; do
            error "  - $service"
        done
        add_issue "integration" "Services not ready" "Ensure all services are running before integration"
        exit 1
    fi
    
    success "All services are running and accessible"
}

connect_prowlarr_to_arr_services() {
    local prowlarr_port=$(get_state ".ports.prowlarr")
    local prowlarr_key=$(get_state ".api_keys.prowlarr")
    local sonarr_port=$(get_state ".ports.sonarr")
    local sonarr_key=$(get_state ".api_keys.sonarr")
    local radarr_port=$(get_state ".ports.radarr")
    local radarr_key=$(get_state ".api_keys.radarr")
    
    if [[ -z "$prowlarr_key" || -z "$sonarr_key" || -z "$radarr_key" ]]; then
        warn "Some API keys missing - Prowlarr connections may need manual setup"
        return 1
    fi
    
    info "Connecting Prowlarr to Sonarr..."
    setup_prowlarr_app_connection "sonarr" "$sonarr_port" "$sonarr_key"
    
    info "Connecting Prowlarr to Radarr..."
    setup_prowlarr_app_connection "radarr" "$radarr_port" "$radarr_key"
    
    success "Prowlarr connections configured"
}

setup_prowlarr_app_connection() {
    local app_name="$1"
    local app_port="$2"
    local app_key="$3"
    
    local prowlarr_port=$(get_state ".ports.prowlarr")
    local prowlarr_key=$(get_state ".api_keys.prowlarr")
    
    local app_config="{
        \"name\": \"${app_name^}\",
        \"implementation\": \"${app_name^}\",
        \"implementationName\": \"${app_name^}\",
        \"infoLink\": \"https://github.com/Prowlarr/Prowlarr\",
        \"tags\": [],
        \"fields\": [
            {\"name\": \"baseUrl\", \"value\": \"http://localhost:$app_port\"},
            {\"name\": \"apiKey\", \"value\": \"$app_key\"},
            {\"name\": \"syncLevel\", \"value\": \"addOnly\"}
        ]
    }"
    
    local response=$(curl -s -X POST "http://localhost:$prowlarr_port/api/v1/applications" \
         -H "Content-Type: application/json" \
         -H "X-Api-Key: $prowlarr_key" \
         -d "$app_config" 2>/dev/null)
    
    if [[ -n "$response" ]]; then
        success "Connected Prowlarr to ${app_name^}"
    else
        warn "Failed to connect Prowlarr to ${app_name^} via API"
        info "Manual setup required in Prowlarr → Settings → Apps"
    fi
}

connect_arr_to_qbittorrent() {
    local qbt_port=$(get_state ".ports.qbittorrent")
    
    info "Setting up qBittorrent download client connections..."
    
    # Connect Sonarr to qBittorrent
    setup_download_client_connection "sonarr" "sonarr"
    
    # Connect Radarr to qBittorrent
    setup_download_client_connection "radarr" "radarr"
    
    success "Download client connections configured"
}

setup_download_client_connection() {
    local service="$1"
    local category="$2"
    
    local service_port=$(get_state ".ports.$service")
    local service_key=$(get_state ".api_keys.$service")
    local qbt_port=$(get_state ".ports.qbittorrent")
    
    local download_client_config="{
        \"enable\": true,
        \"name\": \"qBittorrent\",
        \"implementation\": \"QBittorrent\",
        \"implementationName\": \"qBittorrent\",
        \"infoLink\": \"https://github.com/qbittorrent/qBittorrent\",
        \"tags\": [],
        \"fields\": [
            {\"name\": \"host\", \"value\": \"localhost\"},
            {\"name\": \"port\", \"value\": $qbt_port},
            {\"name\": \"username\", \"value\": \"admin\"},
            {\"name\": \"password\", \"value\": \"password\"},
            {\"name\": \"tvCategory\", \"value\": \"$category\"},
            {\"name\": \"recentTvPriority\", \"value\": 0},
            {\"name\": \"olderTvPriority\", \"value\": 0},
            {\"name\": \"initialState\", \"value\": 0}
        ]
    }"
    
    local response=$(curl -s -X POST "http://localhost:$service_port/api/v3/downloadclient" \
         -H "Content-Type: application/json" \
         -H "X-Api-Key: $service_key" \
         -d "$download_client_config" 2>/dev/null)
    
    if [[ -n "$response" ]]; then
        success "Connected ${service^} to qBittorrent"
    else
        warn "Failed to connect ${service^} to qBittorrent via API"
        info "Manual setup required in ${service^} → Settings → Download Clients"
    fi
}

connect_bazarr_to_arr_services() {
    info "Bazarr integration is configured via config file..."
    
    # Bazarr connections are already set up in the config file during Bazarr setup
    # We just need to verify the connections work
    
    local bazarr_port=$(get_state ".ports.bazarr")
    
    if curl -s "http://localhost:$bazarr_port" >/dev/null 2>&1; then
        success "Bazarr is accessible and should connect to Sonarr/Radarr automatically"
        info "Verify connections in Bazarr → Settings → Sonarr/Radarr"
    else
        warn "Bazarr not accessible for integration verification"
    fi
}

setup_emby_notifications() {
    info "Setting up Emby notification connections..."
    
    # Emby connections to Sonarr/Radarr are typically set up in the *arr services
    setup_emby_connection "sonarr"
    setup_emby_connection "radarr"
    
    success "Emby notification setup attempted"
}

setup_emby_connection() {
    local service="$1"
    local service_port=$(get_state ".ports.$service")
    local service_key=$(get_state ".api_keys.$service")
    local emby_port=$(get_state ".ports.emby")
    
    local emby_connection_config="{
        \"name\": \"Emby\",
        \"implementation\": \"Emby\",
        \"implementationName\": \"Emby\",
        \"infoLink\": \"https://emby.media/\",
        \"tags\": [],
        \"fields\": [
            {\"name\": \"host\", \"value\": \"localhost\"},
            {\"name\": \"port\", \"value\": $emby_port},
            {\"name\": \"apiKey\", \"value\": \"\"},
            {\"name\": \"updateLibrary\", \"value\": true},
            {\"name\": \"onDownload\", \"value\": true},
            {\"name\": \"onUpgrade\", \"value\": true},
            {\"name\": \"onRename\", \"value\": true}
        ]
    }"
    
    local response=$(curl -s -X POST "http://localhost:$service_port/api/v3/notification" \
         -H "Content-Type: application/json" \
         -H "X-Api-Key: $service_key" \
         -d "$emby_connection_config" 2>/dev/null)
    
    if [[ -n "$response" ]]; then
        success "Connected ${service^} to Emby"
        warn "Note: Emby API key needs to be configured manually in ${service^}"
    else
        warn "Failed to connect ${service^} to Emby via API"
        info "Manual setup required in ${service^} → Settings → Connect"
    fi
}

final_system_test() {
    info "Performing final system validation..."
    
    local validation_errors=0
    
    # Check all services are still running
    local services=("qbittorrent" "prowlarr" "sonarr" "radarr" "bazarr" "emby")
    for service in "${services[@]}"; do
        local port=$(get_state ".ports.$service")
        if ! curl -s "http://localhost:$port" >/dev/null 2>&1; then
            error "$service not accessible on port $port"
            ((validation_errors++))
        fi
    done
    
    # Check media directories
    local dirs=("$TV_SHOWS_PATH" "$MOVIES_PATH" "$DOWNLOADS_COMPLETE" "$DOWNLOADS_INCOMPLETE")
    for dir in "${dirs[@]}"; do
        if [[ ! -d "$dir" ]]; then
            error "Directory missing: $dir"
            ((validation_errors++))
        elif [[ ! -w "$dir" ]]; then
            error "Directory not writable: $dir"
            ((validation_errors++))
        fi
    done
    
    # Check API keys
    local api_services=("prowlarr" "sonarr" "radarr")
    for service in "${api_services[@]}"; do
        local api_key=$(get_state ".api_keys.$service")
        if [[ -z "$api_key" || "$api_key" == "null" ]]; then
            error "$service API key missing"
            ((validation_errors++))
        fi
    done
    
    if [[ $validation_errors -gt 0 ]]; then
        add_issue "integration" "Final validation failed with $validation_errors errors" "Review the errors above and fix them manually"
        return 1
    fi
    
    success "Final system validation passed"
    return 0
}

show_final_integration_summary() {
    echo
    echo -e "${C_GREEN}################################################################################${C_RESET}"
    echo -e "${C_GREEN}#                    🎉 MEDIA SERVER SETUP COMPLETE! 🎉                     #${C_RESET}"
    echo -e "${C_GREEN}################################################################################${C_RESET}"
    echo
    echo "Your automated media server is now fully configured and ready to use!"
    echo
    echo -e "${C_CYAN}Access Your Applications:${C_RESET}"
    echo "  🌐 qBittorrent:  http://localhost:$(get_state ".ports.qbittorrent") (admin/password)"
    echo "  🔍 Prowlarr:     http://localhost:$(get_state ".ports.prowlarr")"
    echo "  📺 Sonarr:       http://localhost:$(get_state ".ports.sonarr")"
    echo "  🎬 Radarr:       http://localhost:$(get_state ".ports.radarr")"
    echo "  🗣️ Bazarr:       http://localhost:$(get_state ".ports.bazarr")"
    echo "  📡 Emby:         http://localhost:$(get_state ".ports.emby")"
    echo
    echo -e "${C_YELLOW}Next Steps:${C_RESET}"
    echo "  1. 📝 Complete Emby initial setup wizard"
    echo "  2. 🔑 Create Emby API key and add to Sonarr/Radarr notifications"
    echo "  3. 🔍 Add indexers in Prowlarr (1337x, TorrentGalaxy, etc.)"
    echo "  4. 🗣️ Configure subtitle providers in Bazarr"
    echo "  5. 📺 Add your first TV show in Sonarr!"
    echo "  6. 🎬 Add your first movie in Radarr!"
    echo
    echo -e "${C_BLUE}How It Works:${C_RESET}"
    echo "  • Add shows/movies in Sonarr/Radarr"
    echo "  • They search indexers via Prowlarr"
    echo "  • Downloads are sent to qBittorrent"
    echo "  • Files are moved to your media libraries"
    echo "  • Bazarr adds subtitles automatically"
    echo "  • Emby scans and makes content available"
    echo
    echo -e "${C_GREEN}Media Directories:${C_RESET}"
    echo "  📁 TV Shows: $TV_SHOWS_PATH"
    echo "  📁 Movies:   $MOVIES_PATH"
    echo "  📁 Downloads: $DOWNLOADS_ROOT"
    echo
    echo -e "${C_MAGENTA}Troubleshooting:${C_RESET}"
    echo "  📊 Check status:     ./master-setup.sh → Option 4"
    echo "  📝 View logs:        ./master-setup.sh → Option 9"
    echo "  🔧 Fix permissions: ~/dotfiles/scripts/media/media-manager.sh → Option 5"
    echo
    echo "🎊 Enjoy your automated media server! 🎊"
    echo
}

# === MAIN EXECUTION ===
main() {
    # Log start
    echo "=== Integration Setup Started at $(date) ===" >> "$LOG_DIR/media-setup.log"
    
    # Run cleanup
    cleanup_temp_files
    
    # Run setup
    setup_integration
    
    # Show any outstanding issues
    show_issues
    
    info "Integration setup complete!"
    info "Your media server is now fully automated and ready to use!"
}

# Run main function
main "$@"