#!/bin/bash

# #############################################################################
# Master Media Setup Script
# Orchestrates the complete media server setup process
# #############################################################################

export SCRIPT_COMPONENT="MASTER"

# Get script directory and source utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/shared/utils.sh"

# === SCRIPT DEFINITIONS ===
declare -A SETUP_SCRIPTS=(
    ["01-prerequisites"]="System Foundation"
    ["02-qbittorrent"]="Download Client"
    ["03-prowlarr"]="Indexer Manager"
    ["04-sonarr"]="TV Show Manager"
    ["05-radarr"]="Movie Manager"
    ["06-bazarr"]="Subtitle Manager"
    ["07-emby"]="Media Server"
    ["08-integration"]="Service Integration"
)

# === MAIN FUNCTIONS ===

show_master_menu() {
    clear
    echo -e "${C_CYAN}################################################################################${C_RESET}"
    echo -e "${C_CYAN}#                    Modular Media Setup System                               #${C_RESET}"
    echo -e "${C_CYAN}#                         Master Controller                                   #${C_RESET}"
    echo -e "${C_CYAN}################################################################################${C_RESET}"
    echo
    echo "Choose an option:"
    echo
    echo "  ${C_GREEN}Setup Options:${C_RESET}"
    echo "    1) Run complete setup (all scripts in sequence)"
    echo "    2) Run individual script"
    echo "    3) Resume from last incomplete step"
    echo
    echo "  ${C_BLUE}Status Options:${C_RESET}"
    echo "    4) Show setup status"
    echo "    5) Show system information"
    echo "    6) Show issues and solutions"
    echo
    echo "  ${C_YELLOW}Maintenance Options:${C_RESET}"
    echo "    7) Reset specific component"
    echo "    8) Reset entire system state"
    echo "    9) View logs"
    echo
    echo "    q) Quit"
    echo
}

run_complete_setup() {
    info "Starting complete media server setup..."
    
    # Confirm with user
    echo
    warn "This will set up the complete media server stack:"
    for script in "${!SETUP_SCRIPTS[@]}"; do
        echo "  - $script: ${SETUP_SCRIPTS[$script]}"
    done
    echo
    confirm "Proceed with complete setup?"
    
    # Run each script in sequence
    local failed_scripts=()
    for script in $(printf '%s\n' "${!SETUP_SCRIPTS[@]}" | sort); do
        echo
        info "Running $script: ${SETUP_SCRIPTS[$script]}"
        
        if run_single_script "$script"; then
            success "$script completed successfully"
        else
            error "$script failed"
            failed_scripts+=("$script")
            
            # Ask if user wants to continue
            echo
            warn "Setup script failed. You can:"
            echo "  1) Continue with remaining scripts"
            echo "  2) Stop and fix issues manually"
            echo "  3) Skip this script and continue"
            echo
            read -p "Enter choice [1-3]: " choice
            
            case "$choice" in
                2) error "Setup stopped by user"; return 1 ;;
                3) warn "Skipping $script and continuing..." ;;
                *) warn "Continuing with remaining scripts..." ;;
            esac
        fi
    done
    
    # Show summary
    echo
    if [[ ${#failed_scripts[@]} -eq 0 ]]; then
        success "Complete setup finished successfully!"
        show_final_summary
    else
        warn "Setup completed with some failures:"
        for script in "${failed_scripts[@]}"; do
            error "  - $script: ${SETUP_SCRIPTS[$script]}"
        done
        show_issues
    fi
}

run_individual_script() {
    echo
    info "Available setup scripts:"
    echo
    
    local i=1
    local script_array=()
    for script in $(printf '%s\n' "${!SETUP_SCRIPTS[@]}" | sort); do
        local status=$(get_setup_status "${script#??-}")
        local status_color=""
        case "$status" in
            "completed") status_color="$C_GREEN" ;;
            "running") status_color="$C_YELLOW" ;;
            "failed") status_color="$C_RED" ;;
            *) status_color="$C_WHITE" ;;
        esac
        
        echo "  $i) $script: ${SETUP_SCRIPTS[$script]} ${status_color}[$status]${C_RESET}"
        script_array+=("$script")
        ((i++))
    done
    
    echo
    read -p "Select script to run [1-${#script_array[@]}]: " choice
    
    if [[ "$choice" =~ ^[0-9]+$ ]] && [[ $choice -ge 1 ]] && [[ $choice -le ${#script_array[@]} ]]; then
        local selected_script="${script_array[$((choice-1))]}"
        info "Running $selected_script..."
        
        if run_single_script "$selected_script"; then
            success "$selected_script completed successfully"
        else
            error "$selected_script failed"
            show_issues
        fi
    else
        error "Invalid selection"
    fi
}

run_single_script() {
    local script_name="$1"
    local script_path="$SCRIPT_DIR/$script_name/setup.sh"
    
    if [[ ! -f "$script_path" ]]; then
        error "Script not found: $script_path"
        add_issue "master" "Script missing" "Create script: $script_path"
        return 1
    fi
    
    if [[ ! -x "$script_path" ]]; then
        warn "Script not executable, fixing permissions..."
        chmod +x "$script_path"
    fi
    
    # Run the script
    if "$script_path"; then
        return 0
    else
        return 1
    fi
}

resume_setup() {
    info "Checking for incomplete setup steps..."
    
    local resume_from=""
    for script in $(printf '%s\n' "${!SETUP_SCRIPTS[@]}" | sort); do
        local component="${script#??-}"
        local status=$(get_setup_status "$component")
        
        if [[ "$status" != "completed" ]]; then
            resume_from="$script"
            break
        fi
    done
    
    if [[ -n "$resume_from" ]]; then
        info "Resuming from: $resume_from"
        confirm "Continue setup from $resume_from?"
        
        # Run remaining scripts
        local start_found=false
        for script in $(printf '%s\n' "${!SETUP_SCRIPTS[@]}" | sort); do
            if [[ "$script" == "$resume_from" ]]; then
                start_found=true
            fi
            
            if [[ "$start_found" == true ]]; then
                info "Running $script: ${SETUP_SCRIPTS[$script]}"
                if ! run_single_script "$script"; then
                    error "$script failed"
                    return 1
                fi
            fi
        done
        
        success "Resume setup completed"
    else
        success "All setup steps are already completed"
        show_final_summary
    fi
}

show_setup_status() {
    echo
    info "Setup Status Overview:"
    echo
    
    for script in $(printf '%s\n' "${!SETUP_SCRIPTS[@]}" | sort); do
        local component="${script#??-}"
        local status=$(get_setup_status "$component")
        local status_color=""
        local status_icon=""
        
        case "$status" in
            "completed") 
                status_color="$C_GREEN"
                status_icon="✅"
                ;;
            "running") 
                status_color="$C_YELLOW"
                status_icon="🔄"
                ;;
            "failed") 
                status_color="$C_RED"
                status_icon="❌"
                ;;
            *) 
                status_color="$C_WHITE"
                status_icon="⏸️"
                status="pending"
                ;;
        esac
        
        printf "  %s %s: %s %s[%s]%s\n" \
            "$status_icon" \
            "$script" \
            "${SETUP_SCRIPTS[$script]}" \
            "$status_color" \
            "$status" \
            "$C_RESET"
    done
    
    echo
    show_service_status
    show_port_assignments
}

show_service_status() {
    echo "Service Status:"
    for service in "${!SERVICES[@]}"; do
        if systemctl is-active --quiet "$service.service" 2>/dev/null; then
            echo "  ✅ $service: Running"
        elif systemctl --user is-active --quiet "$service.service" 2>/dev/null; then
            echo "  ✅ $service: Running (user)"
        else
            echo "  ❌ $service: Stopped"
        fi
    done
    echo
}

show_port_assignments() {
    echo "Port Assignments:"
    local ports=$(get_state ".ports")
    if [[ "$ports" != "null" && "$ports" != "" ]]; then
        echo "$ports" | jq -r 'to_entries[] | "  \(.key): \(.value)"'
    else
        echo "  No ports assigned yet"
    fi
    echo
}

show_system_info() {
    echo
    info "System Information:"
    echo
    echo "Media Setup Version: $MEDIA_SETUP_VERSION"
    echo "Setup Directory: $MEDIA_SETUP_DIR"
    echo "State File: $STATE_FILE"
    echo "Log Directory: $LOG_DIR"
    echo
    echo "Paths:"
    echo "  Media Root: $MEDIA_ROOT"
    echo "  Downloads: $DOWNLOADS_ROOT"
    echo "  Dotfiles Apps: $DOTFILES_APPS_DIR"
    echo
    echo "System:"
    echo "  User: $MEDIA_USER"
    echo "  Media Group: $MEDIA_GROUP"
    echo "  OS: $(uname -s) $(uname -r)"
    echo
}

show_final_summary() {
    echo
    echo -e "${C_GREEN}################################################################################${C_RESET}"
    echo -e "${C_GREEN}#                     🎉 SETUP COMPLETE! 🎉                                  #${C_RESET}"
    echo -e "${C_GREEN}################################################################################${C_RESET}"
    echo
    echo "Your media server is now ready! Access your applications:"
    echo
    
    # Show access URLs
    local services=("qbittorrent" "prowlarr" "sonarr" "radarr" "bazarr" "emby")
    for service in "${services[@]}"; do
        local port=$(get_state ".ports.$service")
        if [[ -n "$port" && "$port" != "null" ]]; then
            echo "  🌐 ${service^}: http://localhost:$port"
        fi
    done
    
    echo
    echo "Default credentials (change after first login):"
    echo "  qBittorrent: admin/password"
    echo "  Other services: Set up during first access"
    echo
    echo "Next steps:"
    echo "  1. Configure indexers in Prowlarr"
    echo "  2. Connect Sonarr/Radarr to Prowlarr and qBittorrent"
    echo "  3. Set up Emby libraries"
    echo "  4. Add your first TV show or movie!"
    echo
}

reset_component() {
    echo
    info "Available components to reset:"
    echo
    
    local components=()
    for script in $(printf '%s\n' "${!SETUP_SCRIPTS[@]}" | sort); do
        local component="${script#??-}"
        components+=("$component")
        echo "  ${#components[@]}) $component (${SETUP_SCRIPTS[$script]})"
    done
    
    echo
    read -p "Select component to reset [1-${#components[@]}]: " choice
    
    if [[ "$choice" =~ ^[0-9]+$ ]] && [[ $choice -ge 1 ]] && [[ $choice -le ${#components[@]} ]]; then
        local component="${components[$((choice-1))]}"
        
        warn "This will reset $component to 'pending' state"
        confirm "Are you sure?"
        
        set_setup_status "$component" "pending"
        success "$component reset to pending state"
    else
        error "Invalid selection"
    fi
}

reset_entire_state() {
    echo
    warn "This will reset the entire system state!"
    warn "All progress will be lost and you'll need to start over."
    echo
    confirm "Are you absolutely sure?"
    
    # Backup current state
    local backup_file="$STATE_FILE.backup-$(date +%Y%m%d-%H%M%S)"
    cp "$STATE_FILE" "$backup_file"
    info "Current state backed up to: $backup_file"
    
    # Reset state file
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
    
    success "System state reset to initial state"
}

view_logs() {
    if [[ -f "$LOG_DIR/media-setup.log" ]]; then
        info "Showing recent log entries (last 50 lines):"
        echo
        tail -n 50 "$LOG_DIR/media-setup.log"
    else
        warn "No log file found at: $LOG_DIR/media-setup.log"
    fi
}

# === MAIN EXECUTION ===
main() {
    # Ensure we have the required utilities
    if [[ ! -f "$SCRIPT_DIR/shared/utils.sh" ]]; then
        echo "Error: Shared utilities not found. Please ensure all files are present."
        exit 1
    fi
    
    # Main menu loop
    while true; do
        show_master_menu
        read -p "Enter your choice: " choice
        
        case "$choice" in
            1) run_complete_setup ;;
            2) run_individual_script ;;
            3) resume_setup ;;
            4) show_setup_status ;;
            5) show_system_info ;;
            6) show_issues ;;
            7) reset_component ;;
            8) reset_entire_state ;;
            9) view_logs ;;
            q|Q) info "Exiting..."; exit 0 ;;
            *) warn "Invalid option. Please try again." ;;
        esac
        
        echo
        read -p "Press Enter to continue..."
    done
}

# Make scripts executable
find "$SCRIPT_DIR" -name "setup.sh" -exec chmod +x {} \;

# Run main function
main "$@"