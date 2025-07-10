#!/bin/bash

# qBittorrent-nox Setup Script
# Sets up qBittorrent headless client with user systemd service

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/qbittorrent-setup_$(date +%Y%m%d_%H%M%S).log"

# Ensure log directory exists
mkdir -p "$LOG_DIR"

# Logging functions
log_info() {
    local msg="$1"
    echo -e "\033[36m[INFO]\033[0m $msg" | tee -a "$LOG_FILE"
}

log_success() {
    local msg="$1"
    echo -e "\033[32m[SUCCESS]\033[0m $msg" | tee -a "$LOG_FILE"
}

log_error() {
    local msg="$1"
    echo -e "\033[31m[ERROR]\033[0m $msg" | tee -a "$LOG_FILE"
}

log_warning() {
    local msg="$1"
    echo -e "\033[33m[WARNING]\033[0m $msg" | tee -a "$LOG_FILE"
}

log_section() {
    local msg="$1"
    echo -e "\n\033[35m=== $msg ===\033[0m" | tee -a "$LOG_FILE"
}

# Check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        log_error "This script should not be run as root"
        exit 1
    fi
}

# Check if qbittorrent-nox is installed
check_qbittorrent_installed() {
    if ! command -v qbittorrent-nox &> /dev/null; then
        log_error "qbittorrent-nox is not installed. Please run package installation script first."
        exit 1
    fi
    log_success "qbittorrent-nox is installed"
}

# Clean up any old system service and users
cleanup_old_system_setup() {
    log_info "Cleaning up old system service setup..."
    
    # Stop and disable old system service if it exists
    if systemctl list-unit-files | grep -q "^qbittorrent-nox.service"; then
        log_info "Found old system service, cleaning up..."
        systemctl stop qbittorrent-nox.service 2>/dev/null || true
        systemctl disable qbittorrent-nox.service 2>/dev/null || true
        log_success "Cleaned up old system service"
    fi
    
    # Remove old user wrapper service if it exists
    if [[ -f "$HOME/.config/systemd/user/qbittorrent-nox.service" ]]; then
        local service_content=$(cat "$HOME/.config/systemd/user/qbittorrent-nox.service")
        if [[ "$service_content" =~ "sudo" ]]; then
            log_info "Found old user wrapper service, removing..."
            systemctl --user stop qbittorrent-nox.service 2>/dev/null || true
            systemctl --user disable qbittorrent-nox.service 2>/dev/null || true
            rm -f "$HOME/.config/systemd/user/qbittorrent-nox.service"
            log_success "Removed old user wrapper service"
        fi
    fi
}

# Create user systemd service
create_user_service() {
    log_info "Creating qBittorrent user service..."
    
    local user_service_dir="$HOME/.config/systemd/user"
    local user_service_file="$user_service_dir/qbittorrent-nox.service"
    
    # Create user systemd directory if it doesn't exist
    mkdir -p "$user_service_dir"
    
    # Create proper user service file
    cat > "$user_service_file" << 'EOF'
[Unit]
Description=qBittorrent-nox service
After=network.target

[Service]
ExecStart=/usr/bin/qbittorrent-nox --webui-port=9090
WorkingDirectory=%h/Downloads
Restart=on-failure
TimeoutStopSec=30
KillMode=process

[Install]
WantedBy=default.target
EOF
    
    log_success "Created user service file"
}

# Setup qBittorrent configuration
setup_qbittorrent_config() {
    log_info "Setting up qBittorrent configuration..."
    
    local config_dir="$HOME/.config/qBittorrent"
    local config_file="$config_dir/qBittorrent.conf"
    
    # Create config directory
    mkdir -p "$config_dir"
    
    # Create downloads directory
    mkdir -p "$HOME/Downloads/qBittorrent"
    mkdir -p "$HOME/Downloads/qBittorrent/temp"
    
    # Create initial configuration with port 9090
    cat > "$config_file" << 'EOF'
[BitTorrent]
Session\DefaultSavePath=/home/martin/Downloads/qBittorrent
Session\TempPath=/home/martin/Downloads/qBittorrent/temp

[Core]
AutoDeleteAddedTorrentFile=Never

[Network]
PortRangeMin=6881
Proxy\OnlyForTorrents=false

[Preferences]
Advanced\RecheckOnCompletion=false
Advanced\trackerPort=9000
Bittorrent\AddTrackers=false
Bittorrent\DHT=true
Bittorrent\Encryption=1
Bittorrent\LSD=true
Bittorrent\MaxRatio=-1
Bittorrent\PeX=true
Bittorrent\uTP=true
Connection\PortRangeMin=6881
Connection\UPnP=true
Downloads\SavePath=/home/martin/Downloads/qBittorrent
Downloads\TempPath=/home/martin/Downloads/qBittorrent/temp
General\Locale=
Queueing\MaxActiveDownloads=3
Queueing\MaxActiveTorrents=5
Queueing\MaxActiveUploads=3
WebUI\Address=*
WebUI\AlternativeUIEnabled=false
WebUI\AuthSubnetWhitelistEnabled=false
WebUI\BanDuration=3600
WebUI\CSRFProtection=true
WebUI\ClickjackingProtection=true
WebUI\CustomHTTPHeaders=
WebUI\CustomHTTPHeadersEnabled=false
WebUI\HTTPS\CertificatePath=
WebUI\HTTPS\Enabled=false
WebUI\HTTPS\KeyPath=
WebUI\HostHeaderValidation=true
WebUI\LocalHostAuth=false
WebUI\MaxAuthenticationFailCount=5
WebUI\Port=9090
WebUI\RootFolder=
WebUI\SecureCookie=true
WebUI\ServerDomains=*
WebUI\SessionTimeout=3600
WebUI\UseUPnP=false
WebUI\Username=admin
EOF
    
    log_success "Created qBittorrent configuration with port 9090"
}

# Check for port conflicts
check_port_conflicts() {
    log_info "Checking for port conflicts on 9090..."
    
    if netstat -tuln 2>/dev/null | grep -q ":9090 "; then
        log_warning "Port 9090 is already in use. You may need to stop the current service first."
        log_info "Current processes using port 9090:"
        netstat -tulpn 2>/dev/null | grep ":9090 " || true
    else
        log_success "Port 9090 is available"
    fi
}

# Enable and start the user service
enable_and_start_service() {
    log_info "Enabling and starting qBittorrent user service..."
    
    # Reload systemd user daemon
    systemctl --user daemon-reload
    
    # Enable the service
    systemctl --user enable qbittorrent-nox.service
    log_success "Enabled qbittorrent-nox user service"
    
    # Start the service
    systemctl --user start qbittorrent-nox.service
    
    # Check if service started successfully
    if systemctl --user is-active --quiet qbittorrent-nox.service; then
        log_success "qBittorrent user service started successfully"
    else
        log_warning "qBittorrent service failed to start. Check logs with: journalctl --user -u qbittorrent-nox.service"
    fi
}

# Setup web UI access information
show_access_info() {
    log_section "qBittorrent Setup Complete"
    
    echo "qBittorrent Web UI Access:" | tee -a "$LOG_FILE"
    echo "  URL: http://localhost:9090" | tee -a "$LOG_FILE"
    echo "  Default Username: admin" | tee -a "$LOG_FILE"
    echo "  Default Password: Check service logs for auto-generated password" | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"
    echo "Service Management:" | tee -a "$LOG_FILE"
    echo "  Start:   systemctl --user start qbittorrent-nox.service" | tee -a "$LOG_FILE"
    echo "  Stop:    systemctl --user stop qbittorrent-nox.service" | tee -a "$LOG_FILE"
    echo "  Restart: systemctl --user restart qbittorrent-nox.service" | tee -a "$LOG_FILE"
    echo "  Status:  systemctl --user status qbittorrent-nox.service" | tee -a "$LOG_FILE"
    echo "  Logs:    journalctl --user -u qbittorrent-nox.service -f" | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"
    echo "⚠️  Get the auto-generated password from logs:" | tee -a "$LOG_FILE"
    echo "   journalctl --user -u qbittorrent-nox.service | grep password" | tee -a "$LOG_FILE"
}

# Main execution
main() {
    log_section "qBittorrent-nox Setup"
    log_info "Starting qBittorrent setup for user: $(whoami)"
    log_info "Log file: $LOG_FILE"
    
    check_root
    check_qbittorrent_installed
    cleanup_old_system_setup
    setup_qbittorrent_config
    create_user_service
    check_port_conflicts
    enable_and_start_service
    show_access_info
    
    log_success "qBittorrent setup completed successfully!"
    log_info "Check the log file for details: $LOG_FILE"
}

# Run main function
main "$@"