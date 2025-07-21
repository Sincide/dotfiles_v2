#!/bin/bash

# Safe Network Bridge Setup Script for virt-manager
# This script creates a bridge for VM networking with full backup and rollback

BACKUP_DIR=""
PHYSICAL_INTERFACE="enp5s0"
BRIDGE_NAME="br0"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to create backup
backup_network() {
    print_status "Creating network configuration backup..."
    BACKUP_DIR="$HOME/network-backup-$(date +%Y%m%d-%H%M%S)"
    
    if ! mkdir -p "$BACKUP_DIR"; then
        print_error "Failed to create backup directory"
        return 1
    fi
    
    # Backup NetworkManager connections
    if ! sudo cp -r /etc/NetworkManager/system-connections "$BACKUP_DIR/"; then
        print_error "Failed to backup NetworkManager connections"
        return 1
    fi
    
    # Backup current network state
    ip addr show > "$BACKUP_DIR/ip-addr.txt"
    ip route show > "$BACKUP_DIR/ip-route.txt"
    nmcli connection show > "$BACKUP_DIR/nmcli-connections.txt"
    
    print_status "Backup created at: $BACKUP_DIR"
}

# Function to test connectivity
test_connectivity() {
    print_status "Testing network connectivity..."
    
    # Test local interface
    if ! ip addr show "$PHYSICAL_INTERFACE" | grep -q "inet.*scope global"; then
        print_error "Physical interface $PHYSICAL_INTERFACE has no IP address"
        return 1
    fi
    
    # Test gateway
    GATEWAY=$(ip route show default | awk '{print $3}' | head -1)
    if [[ -z "$GATEWAY" ]]; then
        print_error "No default gateway found"
        return 1
    fi
    
    if ! ping -c 2 -W 3 "$GATEWAY" > /dev/null 2>&1; then
        print_warning "Cannot reach gateway $GATEWAY (may be normal if firewall blocks ping)"
    fi
    
    # Test internet (optional)
    if ! ping -c 2 -W 3 8.8.8.8 > /dev/null 2>&1; then
        print_warning "Cannot reach internet (may be normal if firewall blocks ping)"
    fi
    
    print_status "Network connectivity test passed"
    return 0
}

# Function to create bridge
create_bridge() {
    print_status "Creating bridge interface $BRIDGE_NAME..."
    
    # Check if bridge already exists
    if nmcli connection show "$BRIDGE_NAME" >/dev/null 2>&1; then
        print_warning "Bridge $BRIDGE_NAME already exists. Deleting it first..."
        sudo nmcli connection delete "$BRIDGE_NAME" 2>/dev/null || true
    fi
    
    # Create bridge
    if ! sudo nmcli connection add type bridge con-name "$BRIDGE_NAME" ifname "$BRIDGE_NAME"; then
        print_error "Failed to create bridge"
        return 1
    fi
    
    # Get current IP configuration
    CURRENT_IP=$(ip addr show "$PHYSICAL_INTERFACE" | grep "inet " | grep "scope global" | head -1 | awk '{print $2}')
    GATEWAY=$(ip route show default | awk '{print $3}' | head -1)
    
    if [[ -z "$CURRENT_IP" ]]; then
        print_error "Cannot determine current IP address"
        return 1
    fi
    
    if [[ -z "$GATEWAY" ]]; then
        print_error "Cannot determine gateway"
        return 1
    fi
    
    # Configure bridge with current IP settings
    sudo nmcli connection modify "$BRIDGE_NAME" ipv4.addresses "$CURRENT_IP"
    sudo nmcli connection modify "$BRIDGE_NAME" ipv4.gateway "$GATEWAY"
    sudo nmcli connection modify "$BRIDGE_NAME" ipv4.dns "8.8.8.8,8.8.4.4"
    sudo nmcli connection modify "$BRIDGE_NAME" ipv4.method manual
    sudo nmcli connection modify "$BRIDGE_NAME" connection.autoconnect yes
    
    # Add physical interface as slave
    if ! sudo nmcli connection add type bridge-slave ifname "$PHYSICAL_INTERFACE" master "$BRIDGE_NAME"; then
        print_error "Failed to add interface as bridge slave"
        return 1
    fi
    
    # Ensure bridge slave also auto-connects
    SLAVE_CONN="bridge-slave-$PHYSICAL_INTERFACE"
    sudo nmcli connection modify "$SLAVE_CONN" connection.autoconnect yes
    
    print_status "Bridge created successfully"
    print_status "Current IP: $CURRENT_IP, Gateway: $GATEWAY"
}

# Function to activate bridge
activate_bridge() {
    print_status "Activating bridge (this may briefly interrupt network)..."
    
    # Bring down original connection
    sudo nmcli connection down "$PHYSICAL_INTERFACE"
    
    # Bring up bridge
    sudo nmcli connection up "$BRIDGE_NAME"
    
    # Wait for network to stabilize
    sleep 5
    
    print_status "Bridge activated"
}

# Function to rollback
rollback_network() {
    print_status "Rolling back network configuration..."
    
    # Find and remove bridge slave connection
    SLAVE_CONN=$(nmcli connection show | grep "bridge-slave" | grep "$PHYSICAL_INTERFACE" | awk '{print $1}')
    if [[ -n "$SLAVE_CONN" ]]; then
        sudo nmcli connection delete "$SLAVE_CONN" 2>/dev/null || true
    fi
    
    # Remove bridge connection
    sudo nmcli connection delete "$BRIDGE_NAME" 2>/dev/null || true
    
    # Restore original connection
    if ! sudo nmcli connection up "$PHYSICAL_INTERFACE"; then
        print_error "Failed to restore original connection"
        print_warning "You may need to restart NetworkManager: sudo systemctl restart NetworkManager"
        return 1
    fi
    
    # Wait for network to stabilize
    sleep 5
    
    print_status "Network configuration rolled back"
}

# Function to show bridge status
show_bridge_status() {
    print_status "Current bridge status:"
    echo "Network interfaces:"
    ip addr show | grep -E "^[0-9]+:|inet "
    echo ""
    echo "Active connections:"
    nmcli connection show --active
    echo ""
    echo "Bridge details:"
    if nmcli connection show "$BRIDGE_NAME" >/dev/null 2>&1; then
        nmcli connection show "$BRIDGE_NAME" | grep -E "connection.id|bridge.interface-name|ipv4.addresses|ipv4.gateway"
    else
        echo "Bridge not found"
    fi
}

# Interactive menu
show_menu() {
    echo ""
    echo "=== Safe Network Bridge Setup ==="
    echo "Current interface: $PHYSICAL_INTERFACE"
    echo "Bridge name: $BRIDGE_NAME"
    echo ""
    echo "1) Create backup (ALWAYS DO THIS FIRST)"
    echo "2) Test current connectivity"
    echo "3) Create bridge configuration"
    echo "4) Activate bridge"
    echo "5) Test bridge connectivity"
    echo "6) Show bridge status"
    echo "7) Rollback to original configuration"
    echo "8) Exit"
    echo ""
}

# Main interactive loop
main() {
    if [[ $EUID -ne 0 ]]; then
        print_warning "This script needs sudo privileges for network operations"
    fi
    
    while true; do
        show_menu
        read -p "Choose an option (1-8): " choice
        
        case $choice in
            1)
                backup_network
                ;;
            2)
                test_connectivity
                ;;
            3)
                if [[ -z "$BACKUP_DIR" || ! -d "$BACKUP_DIR" ]]; then
                    print_error "Please create backup first (option 1)"
                    continue
                fi
                create_bridge
                ;;
            4)
                if ! nmcli connection show "$BRIDGE_NAME" >/dev/null 2>&1; then
                    print_error "Bridge not configured. Please create bridge first (option 3)"
                    continue
                fi
                print_warning "This will briefly interrupt your network connection"
                read -p "Continue? (y/N): " confirm
                if [[ $confirm =~ ^[Yy]$ ]]; then
                    activate_bridge
                fi
                ;;
            5)
                test_connectivity
                ;;
            6)
                show_bridge_status
                ;;
            7)
                print_warning "This will remove the bridge and restore original configuration"
                read -p "Continue? (y/N): " confirm
                if [[ $confirm =~ ^[Yy]$ ]]; then
                    rollback_network
                fi
                ;;
            8)
                print_status "Exiting..."
                exit 0
                ;;
            *)
                print_error "Invalid option. Please choose 1-8."
                ;;
        esac
        
        read -p "Press Enter to continue..."
    done
}

# Run main function
main