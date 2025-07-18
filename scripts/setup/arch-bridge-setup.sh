#!/bin/bash

# Arch Linux Network Bridge Setup Script (Following Arch Wiki)
# Uses iproute2 method - safer than NetworkManager approach

BACKUP_DIR=""
PHYSICAL_INTERFACE="enp5s0"
BRIDGE_NAME="br0"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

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
    
    # Backup current state
    ip addr show > "$BACKUP_DIR/ip-addr.txt"
    ip route show > "$BACKUP_DIR/ip-route.txt"
    ip link show > "$BACKUP_DIR/ip-link.txt"
    
    # Save current config for restoration
    CURRENT_IP=$(ip addr show "$PHYSICAL_INTERFACE" | grep "inet " | grep "scope global" | head -1 | awk '{print $2}')
    CURRENT_GATEWAY=$(ip route show default | awk '{print $3}' | head -1)
    
    echo "PHYSICAL_INTERFACE=$PHYSICAL_INTERFACE" > "$BACKUP_DIR/restore-config.sh"
    echo "CURRENT_IP=$CURRENT_IP" >> "$BACKUP_DIR/restore-config.sh"
    echo "CURRENT_GATEWAY=$CURRENT_GATEWAY" >> "$BACKUP_DIR/restore-config.sh"
    echo "BRIDGE_NAME=$BRIDGE_NAME" >> "$BACKUP_DIR/restore-config.sh"
    
    print_status "Backup created at: $BACKUP_DIR"
    print_status "Current IP: $CURRENT_IP, Gateway: $CURRENT_GATEWAY"
}

# Function to test connectivity (read-only)
test_connectivity() {
    print_status "Testing network connectivity..."
    
    # Check interface is up
    if ! ip link show "$PHYSICAL_INTERFACE" | grep -q "state UP"; then
        print_error "Physical interface $PHYSICAL_INTERFACE is down"
        return 1
    fi
    
    # Check has IP
    if ! ip addr show "$PHYSICAL_INTERFACE" | grep -q "inet.*scope global"; then
        print_error "Physical interface $PHYSICAL_INTERFACE has no IP address"
        return 1
    fi
    
    # Check gateway exists
    GATEWAY=$(ip route show default | awk '{print $3}' | head -1)
    if [[ -z "$GATEWAY" ]]; then
        print_error "No default gateway found"
        return 1
    fi
    
    # Test connectivity (non-blocking)
    if ping -c 1 -W 2 "$GATEWAY" > /dev/null 2>&1; then
        print_status "Gateway $GATEWAY is reachable"
    else
        print_warning "Gateway $GATEWAY not reachable (may be normal)"
    fi
    
    print_status "Network connectivity check passed"
}

# Function to create bridge using Arch Wiki method
create_bridge() {
    print_status "Creating bridge using Arch Wiki iproute2 method..."
    
    # Get current network config
    CURRENT_IP=$(ip addr show "$PHYSICAL_INTERFACE" | grep "inet " | grep "scope global" | head -1 | awk '{print $2}')
    CURRENT_GATEWAY=$(ip route show default | awk '{print $3}' | head -1)
    
    if [[ -z "$CURRENT_IP" ]]; then
        print_error "Cannot determine current IP address"
        return 1
    fi
    
    if [[ -z "$CURRENT_GATEWAY" ]]; then
        print_error "Cannot determine current gateway"
        return 1
    fi
    
    print_status "Will use IP: $CURRENT_IP, Gateway: $CURRENT_GATEWAY"
    
    # Step 1: Create bridge interface
    print_status "Creating bridge interface..."
    if ! sudo ip link add name "$BRIDGE_NAME" type bridge; then
        print_error "Failed to create bridge"
        return 1
    fi
    
    # Step 2: Bring bridge up
    print_status "Bringing bridge up..."
    if ! sudo ip link set dev "$BRIDGE_NAME" up; then
        print_error "Failed to bring bridge up"
        sudo ip link delete "$BRIDGE_NAME" 2>/dev/null
        return 1
    fi
    
    # Step 3: Add IP to bridge FIRST (critical for remote connections)
    print_status "Adding IP address to bridge..."
    if ! sudo ip addr add "$CURRENT_IP" dev "$BRIDGE_NAME"; then
        print_error "Failed to add IP to bridge"
        sudo ip link delete "$BRIDGE_NAME" 2>/dev/null
        return 1
    fi
    
    # Step 4: Add default route to bridge
    print_status "Adding default route to bridge..."
    if ! sudo ip route add default via "$CURRENT_GATEWAY" dev "$BRIDGE_NAME"; then
        print_error "Failed to add route to bridge"
        sudo ip addr del "$CURRENT_IP" dev "$BRIDGE_NAME" 2>/dev/null
        sudo ip link delete "$BRIDGE_NAME" 2>/dev/null
        return 1
    fi
    
    print_status "Bridge created successfully (not yet activated)"
    print_status "Physical interface still active - bridge ready for activation"
}

# Function to activate bridge (the risky part)
activate_bridge() {
    print_status "Activating bridge - this will briefly interrupt network..."
    
    # Get current config
    CURRENT_IP=$(ip addr show "$PHYSICAL_INTERFACE" | grep "inet " | grep "scope global" | head -1 | awk '{print $2}')
    CURRENT_GATEWAY=$(ip route show default | awk '{print $3}' | head -1)
    
    # Remove IP from physical interface (this breaks connectivity temporarily)
    print_status "Removing IP from physical interface..."
    if ! sudo ip addr del "$CURRENT_IP" dev "$PHYSICAL_INTERFACE"; then
        print_error "Failed to remove IP from physical interface"
        return 1
    fi
    
    # Remove old default route
    sudo ip route del default via "$CURRENT_GATEWAY" dev "$PHYSICAL_INTERFACE" 2>/dev/null || true
    
    # Add physical interface to bridge (this should restore connectivity)
    print_status "Adding physical interface to bridge..."
    if ! sudo ip link set "$PHYSICAL_INTERFACE" master "$BRIDGE_NAME"; then
        print_error "Failed to add interface to bridge"
        # Emergency restore
        sudo ip addr add "$CURRENT_IP" dev "$PHYSICAL_INTERFACE" 2>/dev/null
        sudo ip route add default via "$CURRENT_GATEWAY" dev "$PHYSICAL_INTERFACE" 2>/dev/null
        return 1
    fi
    
    # Wait for network to stabilize
    sleep 3
    
    print_status "Bridge activated successfully!"
    print_status "Physical interface is now part of bridge $BRIDGE_NAME"
}

# Function to rollback to original state
rollback_network() {
    print_status "Rolling back to original configuration..."
    
    # Load backup config
    if [[ -z "$BACKUP_DIR" || ! -f "$BACKUP_DIR/restore-config.sh" ]]; then
        print_error "No backup found - manual restoration required"
        print_warning "Manual commands:"
        print_warning "  sudo ip link set $PHYSICAL_INTERFACE nomaster"
        print_warning "  sudo ip addr add 10.0.0.100/24 dev $PHYSICAL_INTERFACE"
        print_warning "  sudo ip route add default via 10.0.0.1 dev $PHYSICAL_INTERFACE"
        print_warning "  sudo ip link delete $BRIDGE_NAME"
        return 1
    fi
    
    source "$BACKUP_DIR/restore-config.sh"
    
    # Remove interface from bridge
    print_status "Removing interface from bridge..."
    sudo ip link set "$PHYSICAL_INTERFACE" nomaster 2>/dev/null || true
    
    # Restore IP to physical interface
    print_status "Restoring IP to physical interface..."
    if ! sudo ip addr add "$CURRENT_IP" dev "$PHYSICAL_INTERFACE"; then
        print_error "Failed to restore IP"
        return 1
    fi
    
    # Restore default route
    print_status "Restoring default route..."
    if ! sudo ip route add default via "$CURRENT_GATEWAY" dev "$PHYSICAL_INTERFACE"; then
        print_error "Failed to restore default route"
        return 1
    fi
    
    # Delete bridge
    print_status "Removing bridge..."
    sudo ip link delete "$BRIDGE_NAME" 2>/dev/null || true
    
    # Wait for network to stabilize
    sleep 3
    
    print_status "Network restored to original state"
}

# Function to show current status
show_status() {
    print_status "Current network status:"
    echo ""
    echo "=== Network Interfaces ==="
    ip addr show | grep -E "^[0-9]+:|inet "
    echo ""
    echo "=== Routing Table ==="
    ip route show
    echo ""
    echo "=== Bridge Status ==="
    if ip link show "$BRIDGE_NAME" >/dev/null 2>&1; then
        echo "Bridge $BRIDGE_NAME exists"
        ip link show "$BRIDGE_NAME"
        if ip link show "$PHYSICAL_INTERFACE" | grep -q "master $BRIDGE_NAME"; then
            echo "Physical interface $PHYSICAL_INTERFACE is part of bridge"
        else
            echo "Physical interface $PHYSICAL_INTERFACE is NOT part of bridge"
        fi
    else
        echo "Bridge $BRIDGE_NAME does not exist"
    fi
}

# Interactive menu
show_menu() {
    echo ""
    echo "=== Arch Linux Bridge Setup (iproute2 method) ==="
    echo "Interface: $PHYSICAL_INTERFACE -> Bridge: $BRIDGE_NAME"
    echo ""
    echo "1) Create backup (DO THIS FIRST!)"
    echo "2) Test current connectivity"
    echo "3) Create bridge (safe - doesn't activate)"
    echo "4) Activate bridge (RISKY - brief network interruption)"
    echo "5) Show current status"
    echo "6) Rollback to original state"
    echo "7) Exit"
    echo ""
}

# Main loop
main() {
    if [[ $EUID -eq 0 ]]; then
        print_error "Don't run this script as root - it will use sudo when needed"
        exit 1
    fi
    
    while true; do
        show_menu
        read -p "Choose an option (1-7): " choice
        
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
                if ! ip link show "$BRIDGE_NAME" >/dev/null 2>&1; then
                    print_error "Bridge not created. Please create bridge first (option 3)"
                    continue
                fi
                if ip link show "$PHYSICAL_INTERFACE" | grep -q "master $BRIDGE_NAME"; then
                    print_warning "Bridge already activated"
                    continue
                fi
                print_warning "This will briefly interrupt your network connection!"
                print_warning "Make sure you have console access in case of issues."
                read -p "Continue? (y/N): " confirm
                if [[ $confirm =~ ^[Yy]$ ]]; then
                    activate_bridge
                fi
                ;;
            5)
                show_status
                ;;
            6)
                print_warning "This will restore your original network configuration"
                read -p "Continue? (y/N): " confirm
                if [[ $confirm =~ ^[Yy]$ ]]; then
                    rollback_network
                fi
                ;;
            7)
                print_status "Exiting..."
                exit 0
                ;;
            *)
                print_error "Invalid option. Please choose 1-7."
                ;;
        esac
        
        read -p "Press Enter to continue..."
    done
}

main