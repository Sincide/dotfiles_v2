#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Configuring Snapper + Limine bootloader integration"

# Create /etc/default/limine configuration for limine-snapper-sync
_log INFO "Creating /etc/default/limine configuration"
sudo tee /etc/default/limine > /dev/null << 'EOF'
# EvilSpace Material Design 3 Limine Configuration
# Snapper integration for btrfs snapshot booting

# Basic Settings
TARGET_OS_NAME="EvilSpace"
MAX_SNAPSHOT_ENTRIES=5
SNAPSHOT_FORMAT_CHOICE=5
BOOT_ORDER="*, *fallback, Snapshots"

# UKI Support for UEFI systems
ENABLE_UKI=1
ENABLE_LIMINE_UKI_ENTRY=1

# Bootloader Theme (Material Design 3 colors will be applied)
LIMINE_THEME_OVERRIDE=1
EOF

# Update snapper configuration for bootloader integration
_log INFO "Optimizing snapper configuration for bootloader use"

# Modify root snapper config
if [[ -f /etc/snapper/configs/root ]]; then
    _log INFO "Updating root snapper configuration"
    sudo sed -i 's/^NUMBER_LIMIT=.*/NUMBER_LIMIT="10"/' /etc/snapper/configs/root
    sudo sed -i 's/^NUMBER_LIMIT_IMPORTANT=.*/NUMBER_LIMIT_IMPORTANT="5"/' /etc/snapper/configs/root
    sudo sed -i 's/^TIMELINE_LIMIT_DAILY=.*/TIMELINE_LIMIT_DAILY="7"/' /etc/snapper/configs/root
    sudo sed -i 's/^TIMELINE_LIMIT_HOURLY=.*/TIMELINE_LIMIT_HOURLY="5"/' /etc/snapper/configs/root
    sudo sed -i 's/^TIMELINE_LIMIT_MONTHLY=.*/TIMELINE_LIMIT_MONTHLY="3"/' /etc/snapper/configs/root
else
    _log WARN "Root snapper config not found - run snapper setup first"
fi

# Enable and start limine-snapper-sync service
_log INFO "Enabling limine-snapper-sync service"
sudo systemctl enable limine-snapper-sync.service
sudo systemctl daemon-reload

# Create custom limine theme configuration
_log INFO "Creating Material Design 3 limine theme"
sudo mkdir -p /boot/limine-themes
sudo tee /boot/limine-themes/evilspace.conf > /dev/null << 'EOF'
# EvilSpace Material Design 3 Limine Theme
# Dynamic colors will be updated by theme system

# Background and text colors (Material Design 3 dark theme)
BACKGROUND_COLOUR=0x0f1416
FOREGROUND_COLOUR=0xdee3e6
SELECTION_BACKGROUND_COLOUR=0x88d1ec
SELECTION_FOREGROUND_COLOUR=0x003543

# Brand colors
BRAND_COLOUR=0x88d1ec
BRAND_BACKGROUND_COLOUR=0x0f1416

# Interface styling
MARGIN=64
MARGIN_GRADIENT=8
MENU_BRANDING_POS=bottom-centre

# Custom branding
MENU_BRANDING="EvilSpace Bootloader"
EOF

# Update /etc/default/limine to use custom theme
_log INFO "Enabling custom theme in limine configuration"
sudo tee -a /etc/default/limine > /dev/null << 'EOF'

# Custom Theme Path
LIMINE_THEME_PATH="/boot/limine-themes/evilspace.conf"
EOF

# Create snapshot management script
_log INFO "Creating EvilSpace snapshot management script"
sudo tee /usr/local/bin/evilspace-snapshot > /dev/null << 'EOF'
#!/bin/bash
# EvilSpace Snapshot Management Script
# Wrapper around snapper for system snapshots

case "${1:-}" in
    create)
        echo "Creating system snapshot..."
        sudo snapper -c root create --type single --description "Manual snapshot - $(date)"
        sudo snapper -c home create --type single --description "Manual snapshot - $(date)"
        echo "Snapshot created successfully"
        sudo systemctl start limine-snapper-sync.service
        ;;
    list)
        echo "Root snapshots:"
        sudo snapper -c root list
        echo -e "\nHome snapshots:"
        sudo snapper -c home list
        ;;
    delete)
        if [[ -z "${2:-}" ]]; then
            echo "Usage: evilspace-snapshot delete <snapshot_number>"
            exit 1
        fi
        echo "Deleting snapshot $2..."
        sudo snapper -c root delete "$2" 2>/dev/null || true
        sudo snapper -c home delete "$2" 2>/dev/null || true
        sudo systemctl start limine-snapper-sync.service
        ;;
    sync)
        echo "Syncing bootloader entries..."
        sudo systemctl start limine-snapper-sync.service
        echo "Bootloader sync complete"
        ;;
    *)
        echo "EvilSpace Snapshot Management"
        echo "Usage: evilspace-snapshot {create|list|delete <num>|sync}"
        echo ""
        echo "Commands:"
        echo "  create    - Create new manual snapshot"
        echo "  list      - List all snapshots"
        echo "  delete    - Delete snapshot by number"
        echo "  sync      - Sync bootloader entries"
        ;;
esac
EOF

sudo chmod +x /usr/local/bin/evilspace-snapshot

# Trigger initial bootloader sync
_log INFO "Performing initial bootloader synchronization"
if sudo systemctl is-active --quiet snapper-timeline.timer; then
    sudo systemctl start limine-snapper-sync.service || _log WARN "Initial sync failed - will sync on next snapshot creation"
fi

_log SUCCESS "Snapper + Limine integration configured successfully"
_log INFO "Use 'evilspace-snapshot create' to create manual snapshots"
_log INFO "Bootloader will show up to 5 recent snapshots for recovery"
_log INFO "Snapshots are created automatically via snapper timeline"