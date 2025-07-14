#!/bin/bash

# #############################################################################
# Prerequisites Setup Script
# This script sets up the foundation for the entire media server system
# #############################################################################

export SCRIPT_COMPONENT="PREREQUISITES"

# Get script directory and source utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../shared/utils.sh"

# === MAIN SETUP FUNCTION ===
setup_prerequisites() {
    show_header "Prerequisites" "System Foundation Setup"
    
    # Check if already completed
    local status=$(get_setup_status "prerequisites")
    if [[ "$status" == "completed" ]]; then
        info "Prerequisites already completed. Re-running for validation..."
    fi
    
    set_setup_status "prerequisites" "running"
    
    # Step 1: Basic System Checks
    info "Step 1: Performing basic system checks..."
    check_root
    check_arch_linux
    check_yay_installed
    check_mount_points
    
    # Step 2: Install Required Packages
    info "Step 2: Installing required packages..."
    install_required_packages
    
    # Step 3: Setup Media Group and Users
    info "Step 3: Setting up media group and user permissions..."
    setup_media_group
    
    # Step 4: Create Directory Structure
    info "Step 4: Creating media directory structure..."
    create_media_paths
    setup_dotfiles_structure
    
    # Step 5: Initialize System Services
    info "Step 5: Checking system services availability..."
    check_systemd_services
    
    # Step 6: Validate Prerequisites
    info "Step 6: Validating prerequisites completion..."
    validate_prerequisites
    
    set_setup_status "prerequisites" "completed"
    success "Prerequisites setup completed successfully!"
    show_summary "Prerequisites"
}

# === HELPER FUNCTIONS ===

check_arch_linux() {
    if [[ ! -f /etc/arch-release ]]; then
        add_issue "prerequisites" "Not running on Arch Linux" "This system is designed for Arch Linux. Please use an Arch-based distribution."
        exit 1
    fi
    success "Arch Linux detected"
}

check_yay_installed() {
    if ! check_command "yay"; then
        add_issue "prerequisites" "yay AUR helper not found" "Install yay: sudo pacman -S --needed git base-devel && git clone https://aur.archlinux.org/yay.git && cd yay && makepkg -si"
        exit 1
    fi
    success "yay AUR helper found"
}

check_mount_points() {
    local issues_found=false
    
    # Check media mount point
    if [[ ! -d "$MEDIA_ROOT" ]]; then
        warn "Media directory $MEDIA_ROOT does not exist"
        confirm "Create media directory at $MEDIA_ROOT?"
        sudo mkdir -p "$MEDIA_ROOT"
        sudo chown "$MEDIA_USER:$MEDIA_USER" "$MEDIA_ROOT"
    fi
    
    # Check backup mount point
    if [[ ! -d "$BACKUP_ROOT" ]]; then
        warn "Backup directory $BACKUP_ROOT does not exist"
        confirm "Create backup directory at $BACKUP_ROOT?"
        sudo mkdir -p "$BACKUP_ROOT" 
        sudo chown "$MEDIA_USER:$MEDIA_USER" "$BACKUP_ROOT"
    fi
    
    # Test write permissions
    if ! touch "$MEDIA_ROOT/.test" 2>/dev/null; then
        add_issue "prerequisites" "Cannot write to media directory" "Fix permissions: sudo chown -R $MEDIA_USER:$MEDIA_GROUP $MEDIA_ROOT"
        exit 1
    else
        rm -f "$MEDIA_ROOT/.test"
        success "Media directory permissions OK"
    fi
    
    # Check available space
    local available_space=$(df "$MEDIA_ROOT" | awk 'NR==2 {print $4}')
    local available_gb=$((available_space / 1024 / 1024))
    
    if [[ $available_gb -lt 10 ]]; then
        warn "Low disk space on media drive: ${available_gb}GB available"
        add_issue "prerequisites" "Low disk space on media drive" "Ensure adequate free space for media downloads"
    else
        success "Adequate disk space available: ${available_gb}GB"
    fi
}

install_required_packages() {
    info "Checking for required packages..."
    
    local missing_packages=()
    for package in "${REQUIRED_PACKAGES[@]}"; do
        if ! check_package "$package"; then
            missing_packages+=("$package")
        fi
    done
    
    if [[ ${#missing_packages[@]} -gt 0 ]]; then
        warn "Missing packages: ${missing_packages[*]}"
        confirm "Install missing packages?"
        
        if ! install_packages "${missing_packages[@]}"; then
            add_issue "prerequisites" "Package installation failed" "Manually install: yay -S ${missing_packages[*]}"
            exit 1
        fi
    fi
    
    success "All required packages are installed"
}

setup_media_group() {
    # Create media group if it doesn't exist
    if ! getent group "$MEDIA_GROUP" >/dev/null 2>&1; then
        info "Creating media group: $MEDIA_GROUP"
        sudo groupadd "$MEDIA_GROUP"
        success "Media group created"
    else
        success "Media group already exists"
    fi
    
    # Add current user to media group
    if ! groups "$MEDIA_USER" | grep -q "\b$MEDIA_GROUP\b"; then
        info "Adding $MEDIA_USER to $MEDIA_GROUP group"
        sudo usermod -aG "$MEDIA_GROUP" "$MEDIA_USER"
        warn "You may need to log out and back in for group changes to take effect"
        success "User added to media group"
    else
        success "User already in media group"
    fi
    
    # Add service users to media group
    local service_users=("qbittorrent" "prowlarr" "sonarr" "radarr" "bazarr" "emby")
    for user in "${service_users[@]}"; do
        if getent passwd "$user" >/dev/null 2>&1; then
            if ! groups "$user" | grep -q "\b$MEDIA_GROUP\b"; then
                info "Adding $user to $MEDIA_GROUP group"
                sudo usermod -aG "$MEDIA_GROUP" "$user" 2>/dev/null || true
            fi
        fi
    done
}

setup_dotfiles_structure() {
    info "Setting up dotfiles structure for configurations..."
    
    # Create app directories in dotfiles
    local app_dirs=("qbittorrent" "prowlarr" "sonarr" "radarr" "bazarr" "emby")
    for app in "${app_dirs[@]}"; do
        mkdir -p "$DOTFILES_APPS_DIR/$app"
    done
    
    success "Dotfiles structure created"
    set_state ".paths.dotfiles_apps" "$DOTFILES_APPS_DIR"
}

check_systemd_services() {
    info "Checking systemd service availability..."
    
    local services_found=0
    local total_services=${#SERVICES[@]}
    
    for service in "${!SERVICES[@]}"; do
        if systemctl list-unit-files | grep -q "^$service.service" || 
           systemctl --user list-unit-files | grep -q "^$service.service"; then
            debug "$service service available"
            ((services_found++))
        else
            warn "$service service not found (will be available after package installation)"
        fi
    done
    
    info "Found $services_found/$total_services services"
}

validate_prerequisites() {
    info "Running final validation checks..."
    
    local validation_errors=0
    
    # Check packages
    for package in "${REQUIRED_PACKAGES[@]}"; do
        if ! check_package "$package"; then
            error "Package missing: $package"
            ((validation_errors++))
        fi
    done
    
    # Check directories
    local dirs=("$MEDIA_ROOT" "$BACKUP_ROOT" "$DOTFILES_APPS_DIR")
    for dir in "${dirs[@]}"; do
        if [[ ! -d "$dir" ]]; then
            error "Directory missing: $dir"
            ((validation_errors++))
        fi
    done
    
    # Check group membership
    if ! groups "$MEDIA_USER" | grep -q "\b$MEDIA_GROUP\b"; then
        error "User $MEDIA_USER not in $MEDIA_GROUP group"
        ((validation_errors++))
    fi
    
    # Check state file
    if [[ ! -f "$STATE_FILE" ]]; then
        error "State file missing: $STATE_FILE"
        ((validation_errors++))
    fi
    
    if [[ $validation_errors -gt 0 ]]; then
        add_issue "prerequisites" "Validation failed with $validation_errors errors" "Review the errors above and fix them manually"
        exit 1
    fi
    
    success "All validation checks passed"
}

# === MAIN EXECUTION ===
main() {
    # Ensure we have a clean log for this run
    echo "=== Prerequisites Setup Started at $(date) ===" >> "$LOG_DIR/media-setup.log"
    
    # Run cleanup
    cleanup_temp_files
    
    # Run setup
    setup_prerequisites
    
    # Show any outstanding issues
    show_issues
    
    info "Prerequisites setup complete. You can now run the individual application setup scripts."
    info "Next: Run 02-qbittorrent/setup.sh"
}

# Run main function
main "$@"