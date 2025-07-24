#!/bin/bash

# Torrent Client Setup Script
# Interactive selection between qBittorrent, Deluge, and Transmission
# Sets up the selected client with user systemd service

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/torrent-client-setup_$(date +%Y%m%d_%H%M%S).log"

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

# Interactive client selection
select_torrent_client() {
    echo -e "\n\033[35m=== Torrent Client Selection ===\033[0m"
    echo "Choose your preferred torrent client:"
    echo ""
    echo "1) qBittorrent-nox (Current, Web UI on port 9090)"
    echo "   - Good all-around choice"
    echo "   - Feature-rich web interface"
    echo "   - Moderate resource usage"
    echo ""
    echo "2) Deluge (Recommended for *arr stack)"
    echo "   - Best for automation (Radarr/Sonarr)"
    echo "   - Reliable API and label support"
    echo "   - Daemon + Web UI on port 8112"
    echo ""
    echo "3) Transmission (Lightweight)"
    echo "   - Minimal resource usage"
    echo "   - Simple web interface on port 9091"
    echo "   - Good for low-end systems"
    echo ""
    
    while true; do
        read -p "Enter your choice (1-3): " choice
        case $choice in
            1)
                SELECTED_CLIENT="qbittorrent"
                PACKAGE_NAME="qbittorrent-nox"
                break
                ;;
            2)
                SELECTED_CLIENT="deluge"
                PACKAGE_NAME="deluge"
                break
                ;;
            3)
                SELECTED_CLIENT="transmission"
                PACKAGE_NAME="transmission-cli"
                break
                ;;
            *)
                echo "Invalid choice. Please enter 1, 2, or 3."
                ;;
        esac
    done
    
    log_info "Selected torrent client: $SELECTED_CLIENT"
}

# Check if selected client is installed
check_client_installed() {
    local client_cmd=""
    case $SELECTED_CLIENT in
        "qbittorrent")
            client_cmd="qbittorrent-nox"
            ;;
        "deluge")
            client_cmd="deluged"
            ;;
        "transmission")
            client_cmd="transmission-daemon"
            ;;
    esac
    
    if ! command -v "$client_cmd" &> /dev/null; then
        log_warning "$PACKAGE_NAME is not installed. Installing now..."
        if ! yay -S --noconfirm "$PACKAGE_NAME"; then
            log_error "Failed to install $PACKAGE_NAME"
            exit 1
        fi
        log_success "$PACKAGE_NAME installed successfully"
    else
        log_success "$client_cmd is already installed"
    fi
}

# Cleanup old torrent client services
cleanup_old_services() {
    log_info "Cleaning up old torrent client services..."
    
    # Stop and disable all possible torrent services
    for service in qbittorrent-nox deluged deluge-web transmission; do
        # System services
        if systemctl list-unit-files | grep -q "^${service}.service"; then
            systemctl stop "${service}.service" 2>/dev/null || true
            systemctl disable "${service}.service" 2>/dev/null || true
            log_info "Cleaned up system service: $service"
        fi
        
        # User services
        if systemctl --user list-unit-files 2>/dev/null | grep -q "^${service}.service"; then
            systemctl --user stop "${service}.service" 2>/dev/null || true
            systemctl --user disable "${service}.service" 2>/dev/null || true
            log_info "Cleaned up user service: $service"
        fi
    done
    
    log_success "Cleaned up old torrent client services"
}

# Setup qBittorrent
setup_qbittorrent() {
    log_section "Setting up qBittorrent-nox"
    
    local user_service_dir="$HOME/.config/systemd/user"
    local user_service_file="$user_service_dir/qbittorrent-nox.service"
    
    mkdir -p "$user_service_dir"
    mkdir -p "$HOME/Downloads/qBittorrent"
    mkdir -p "$HOME/Downloads/qBittorrent/temp"
    
    # Create user service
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
    
    # Create config
    local config_dir="$HOME/.config/qBittorrent"
    mkdir -p "$config_dir"
    
    cat > "$config_dir/qBittorrent.conf" << EOF
[BitTorrent]
Session\DefaultSavePath=$HOME/Downloads/qBittorrent
Session\TempPath=$HOME/Downloads/qBittorrent/temp

[Network]
PortRangeMin=6881

[Preferences]
Connection\PortRangeMin=6881
Downloads\SavePath=$HOME/Downloads/qBittorrent
Downloads\TempPath=$HOME/Downloads/qBittorrent/temp
WebUI\Address=*
WebUI\Port=9090
WebUI\Username=admin
EOF
    
    # Enable and start service
    systemctl --user daemon-reload
    systemctl --user enable qbittorrent-nox.service
    systemctl --user start qbittorrent-nox.service
    
    echo "qBittorrent Web UI: http://localhost:9090 (admin/check logs for password)"
}

# Setup Deluge
setup_deluge() {
    log_section "Setting up Deluge"
    
    local user_service_dir="$HOME/.config/systemd/user"
    mkdir -p "$user_service_dir"
    mkdir -p "$HOME/Downloads/Deluge"
    mkdir -p "$HOME/Downloads/Deluge/temp"
    
    # Create deluged service
    cat > "$user_service_dir/deluged.service" << 'EOF'
[Unit]
Description=Deluge Bittorrent Client Daemon
After=network.target

[Service]
ExecStart=/usr/bin/deluged -d
Restart=on-failure
TimeoutStopSec=30

[Install]
WantedBy=default.target
EOF
    
    # Create deluge-web service
    cat > "$user_service_dir/deluge-web.service" << 'EOF'
[Unit]
Description=Deluge Bittorrent Client Web UI
After=network.target deluged.service
Requires=deluged.service

[Service]
ExecStart=/usr/bin/deluge-web -d
Restart=on-failure
TimeoutStopSec=30

[Install]
WantedBy=default.target
EOF
    
    # Create config directory
    mkdir -p "$HOME/.config/deluge"
    
    # Enable and start services
    systemctl --user daemon-reload
    systemctl --user enable deluged.service deluge-web.service
    systemctl --user start deluged.service deluge-web.service
    
    echo "Deluge Web UI: http://localhost:8112 (Default password: deluge)"
}

# Setup Transmission
setup_transmission() {
    log_section "Setting up Transmission"
    
    local user_service_dir="$HOME/.config/systemd/user"
    mkdir -p "$user_service_dir"
    mkdir -p "$HOME/Downloads/Transmission"
    mkdir -p "$HOME/Downloads/Transmission/temp"
    
    # Create transmission service
    cat > "$user_service_dir/transmission.service" << 'EOF'
[Unit]
Description=Transmission BitTorrent Daemon
After=network.target

[Service]
ExecStart=/usr/bin/transmission-daemon --foreground --config-dir=%h/.config/transmission-daemon
Restart=on-failure
TimeoutStopSec=30

[Install]
WantedBy=default.target
EOF
    
    # Create config
    mkdir -p "$HOME/.config/transmission-daemon"
    
    cat > "$HOME/.config/transmission-daemon/settings.json" << EOF
{
    "download-dir": "$HOME/Downloads/Transmission",
    "incomplete-dir": "$HOME/Downloads/Transmission/temp",
    "incomplete-dir-enabled": true,
    "peer-port": 6881,
    "rpc-bind-address": "0.0.0.0",
    "rpc-enabled": true,
    "rpc-password": "transmission",
    "rpc-port": 9091,
    "rpc-url": "/transmission/",
    "rpc-username": "admin",
    "rpc-whitelist": "127.0.0.1,192.168.*.*,10.*.*.*",
    "rpc-whitelist-enabled": true
}
EOF
    
    # Enable and start service
    systemctl --user daemon-reload
    systemctl --user enable transmission.service
    systemctl --user start transmission.service
    
    echo "Transmission Web UI: http://localhost:9091 (admin/transmission)"
}

# Show final setup information
show_setup_info() {
    log_section "Torrent Client Setup Complete"
    
    case $SELECTED_CLIENT in
        "qbittorrent")
            echo "qBittorrent Web UI: http://localhost:9090"
            echo "Username: admin"
            echo "Password: Check logs with 'journalctl --user -u qbittorrent-nox.service | grep password'"
            echo "Service: systemctl --user {start|stop|restart} qbittorrent-nox.service"
            ;;
        "deluge")
            echo "Deluge Web UI: http://localhost:8112"
            echo "Default password: deluge"
            echo "Services: systemctl --user {start|stop|restart} deluged.service deluge-web.service"
            ;;
        "transmission")
            echo "Transmission Web UI: http://localhost:9091"
            echo "Username: admin"
            echo "Password: transmission" 
            echo "Service: systemctl --user {start|stop|restart} transmission.service"
            ;;
    esac
    
    echo ""
    echo "For *arr stack integration:"
    echo "- Host: localhost"
    case $SELECTED_CLIENT in
        "qbittorrent") echo "- Port: 9090" ;;
        "deluge") echo "- Port: 58846 (daemon port)" ;;
        "transmission") echo "- Port: 9091" ;;
    esac
    echo "- Download path: $HOME/Downloads/$SELECTED_CLIENT"
}

# Main execution
main() {
    log_section "Torrent Client Setup"
    log_info "Starting torrent client setup for user: $(whoami)"
    log_info "Log file: $LOG_FILE"
    
    check_root
    select_torrent_client
    check_client_installed
    cleanup_old_services
    
    case $SELECTED_CLIENT in
        "qbittorrent")
            setup_qbittorrent
            ;;
        "deluge")
            setup_deluge
            ;;
        "transmission")
            setup_transmission
            ;;
    esac
    
    show_setup_info
    
    log_success "Torrent client setup completed successfully!"
    log_info "Check the log file for details: $LOG_FILE"
}

# Run main function
main "$@"