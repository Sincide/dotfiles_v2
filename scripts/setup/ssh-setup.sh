#!/bin/bash

# Interactive SSH & Git Setup Script
# Clean, focused script for SSH key management and Git configuration

set -euo pipefail

# Configuration
readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly SSH_DIR="$HOME/.ssh"
readonly BACKUP_DIR="$DOTFILES_DIR/backups/ssh"
readonly LOG_FILE="$DOTFILES_DIR/logs/ssh-setup_$(date +%Y%m%d_%H%M%S).log"

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[0;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m'

# Ensure directories exist
mkdir -p "$DOTFILES_DIR/logs" "$BACKUP_DIR"

# Logging functions
log() {
    echo "$(date +'%Y-%m-%d %H:%M:%S') $1" >> "$LOG_FILE"
    echo -e "$1"
}

log_info() { log "${BLUE}[INFO]${NC} $1"; }
log_success() { log "${GREEN}[SUCCESS]${NC} $1"; }
log_error() { log "${RED}[ERROR]${NC} $1"; }
log_warning() { log "${YELLOW}[WARNING]${NC} $1"; }
log_section() { log "${CYAN}=== $1 ===${NC}"; }

# Show main menu
show_menu() {
    clear
    echo -e "${CYAN}🔐 Interactive SSH & Git Setup${NC}"
    echo -e "${BLUE}================================${NC}"
    echo
    echo "Choose an option:"
    echo -e "  ${GREEN}1.${NC} 🔧 Setup Git Configuration (username/email)"
    echo -e "  ${GREEN}2.${NC} 🔑 Generate SSH Keys"
    echo -e "  ${GREEN}3.${NC} 💾 Backup SSH Keys (encrypted)"
    echo -e "  ${GREEN}4.${NC} 📥 Restore SSH Keys (from backup)"
    echo -e "  ${GREEN}5.${NC} 📋 Show Current Status"
    echo -e "  ${GREEN}6.${NC} 🚀 Complete Setup (all steps)"
    echo -e "  ${GREEN}7.${NC} ❌ Exit"
    echo
}

# Get user choice
get_choice() {
    while true; do
        read -p "Enter your choice (1-7): " choice
        case $choice in
            [1-7]) break ;;
            *) echo -e "${RED}Invalid choice. Please enter 1-7.${NC}" ;;
        esac
    done
}

# Setup Git configuration
setup_git_config() {
    log_section "Git Configuration Setup"
    
    # Check current config
    local current_name=$(git config --global user.name 2>/dev/null || echo "")
    local current_email=$(git config --global user.email 2>/dev/null || echo "")
    
    if [[ -n "$current_name" && -n "$current_email" ]]; then
        echo -e "${GREEN}Current Git configuration:${NC}"
        echo "  Name:  $current_name"
        echo "  Email: $current_email"
        echo
        read -p "Do you want to change this configuration? (y/N): " -n 1 -r
        echo
        [[ ! $REPLY =~ ^[Yy]$ ]] && return 0
    fi
    
    # Get new configuration
    echo "Enter your Git configuration:"
    read -p "Full Name: " git_name
    read -p "Email Address: " git_email
    
    # Validate email format
    if [[ ! "$git_email" =~ ^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
        log_error "Invalid email format!"
        return 1
    fi
    
    # Set configuration
    if git config --global user.name "$git_name" && git config --global user.email "$git_email"; then
        log_success "Git configuration updated!"
        echo "  Name:  $git_name"
        echo "  Email: $git_email"
    else
        log_error "Failed to set Git configuration"
        return 1
    fi
}

# Generate SSH keys
generate_ssh_keys() {
    log_section "SSH Key Generation"
    
    # Check for existing keys
    local existing_keys=($(find "$SSH_DIR" -name "id_*" -not -name "*.pub" 2>/dev/null || true))
    if [[ ${#existing_keys[@]} -gt 0 ]]; then
        echo -e "${YELLOW}Existing SSH keys found:${NC}"
        for key in "${existing_keys[@]}"; do
            echo "  $(basename "$key")"
        done
        echo
        read -p "Generate new keys anyway? (y/N): " -n 1 -r
        echo
        [[ ! $REPLY =~ ^[Yy]$ ]] && return 0
    fi
    
    # Get email for key
    local email=$(git config --global user.email 2>/dev/null || echo "")
    if [[ -z "$email" ]]; then
        read -p "Enter email for SSH key: " email
    else
        echo "Using email from Git config: $email"
    fi
    
    # Choose key type
    echo "Choose SSH key type:"
    echo "  1. ed25519 (recommended, modern)"
    echo "  2. rsa (legacy compatibility)"
    read -p "Choice (1-2): " key_choice
    
    local key_type="ed25519"
    local key_args="-t ed25519"
    if [[ "$key_choice" == "2" ]]; then
        key_type="rsa"
        key_args="-t rsa -b 4096"
    fi
    
    # Choose key purpose
    echo "Choose key purpose:"
    echo "  1. GitHub"
    echo "  2. GitLab" 
    echo "  3. Generic (default)"
    read -p "Choice (1-3): " purpose_choice
    
    local key_name="id_${key_type}"
    case $purpose_choice in
        1) key_name="id_${key_type}_github" ;;
        2) key_name="id_${key_type}_gitlab" ;;
        *) key_name="id_${key_type}" ;;
    esac
    
    # Generate key
    local key_path="$SSH_DIR/$key_name"
    mkdir -p "$SSH_DIR"
    
    log_info "Generating SSH key: $key_name"
    if ssh-keygen $key_args -C "$email" -f "$key_path" -N ""; then
        chmod 600 "$key_path"
        chmod 644 "$key_path.pub"
        log_success "SSH key generated: $key_path"
        
        echo
        echo -e "${GREEN}Your public key:${NC}"
        cat "$key_path.pub"
        echo
        echo -e "${BLUE}Add this key to your Git platform:${NC}"
        case $purpose_choice in
            1) echo "GitHub: https://github.com/settings/ssh/new" ;;
            2) echo "GitLab: https://gitlab.com/-/user_settings/ssh_keys" ;;
            *) echo "Add to your preferred Git platform" ;;
        esac
    else
        log_error "Failed to generate SSH key"
        return 1
    fi
}

# Backup SSH keys
backup_ssh_keys() {
    log_section "SSH Keys Backup"
    
    if [[ ! -d "$SSH_DIR" ]]; then
        log_error "No SSH directory found at $SSH_DIR"
        return 1
    fi
    
    local ssh_files=($(find "$SSH_DIR" -type f 2>/dev/null || true))
    if [[ ${#ssh_files[@]} -eq 0 ]]; then
        log_error "No SSH files found to backup"
        return 1
    fi
    
    echo -e "${BLUE}Files to backup:${NC}"
    for file in "${ssh_files[@]}"; do
        echo "  $(basename "$file")"
    done
    echo
    
    read -p "Continue with backup? (Y/n): " -n 1 -r
    echo
    [[ $REPLY =~ ^[Nn]$ ]] && return 0
    
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local backup_file="$BACKUP_DIR/ssh-backup-$timestamp.tar.gz.gpg"
    
    # Create encrypted backup
    log_info "Creating encrypted backup..."
    echo -e "${YELLOW}You'll need to enter a passphrase for encryption.${NC}"
    
    if tar -czf - -C "$HOME" .ssh | gpg --symmetric --cipher-algo AES256 --output "$backup_file"; then
        local size=$(du -h "$backup_file" | cut -f1)
        log_success "Backup created: ssh-backup-$timestamp.tar.gz.gpg ($size)"
        
        # Create info file
        cat > "$BACKUP_DIR/backup-info-$timestamp.txt" << EOF
SSH Backup Information
=====================
Date: $(date)
Backup File: ssh-backup-$timestamp.tar.gz.gpg
Files Backed Up:
$(find "$SSH_DIR" -type f -exec basename {} \; | sort)

To restore:
./ssh-setup.sh (choose restore option)
EOF
        log_success "Backup info saved"
    else
        log_error "Backup failed"
        return 1
    fi
}

# Restore SSH keys
restore_ssh_keys() {
    log_section "SSH Keys Restore"
    
    local backups=($(find "$BACKUP_DIR" -name "ssh-backup-*.tar.gz.gpg" 2>/dev/null | sort -r || true))
    if [[ ${#backups[@]} -eq 0 ]]; then
        log_error "No backups found in $BACKUP_DIR"
        return 1
    fi
    
    echo -e "${BLUE}Available backups:${NC}"
    for i in "${!backups[@]}"; do
        local file="${backups[$i]}"
        local name=$(basename "$file")
        local size=$(du -h "$file" | cut -f1)
        echo "  $((i+1)). $name ($size)"
    done
    echo
    
    read -p "Select backup to restore (1-${#backups[@]}): " selection
    if [[ ! "$selection" =~ ^[0-9]+$ ]] || [[ "$selection" -lt 1 ]] || [[ "$selection" -gt "${#backups[@]}" ]]; then
        log_error "Invalid selection"
        return 1
    fi
    
    local selected_backup="${backups[$((selection-1))]}"
    log_info "Restoring: $(basename "$selected_backup")"
    
    # Backup current SSH directory if it exists
    if [[ -d "$SSH_DIR" ]]; then
        local current_backup="$SSH_DIR.backup.$(date +%Y%m%d_%H%M%S)"
        cp -r "$SSH_DIR" "$current_backup"
        log_info "Current SSH directory backed up to: $current_backup"
    fi
    
    # Decrypt and restore
    echo -e "${YELLOW}Enter the passphrase used for encryption:${NC}"
    if gpg --decrypt "$selected_backup" | tar -xzf - -C "$HOME"; then
        chmod 700 "$SSH_DIR"
        chmod 600 "$SSH_DIR"/id_* 2>/dev/null || true
        chmod 644 "$SSH_DIR"/*.pub 2>/dev/null || true
        log_success "SSH keys restored successfully!"
    else
        log_error "Failed to restore backup"
        return 1
    fi
}

# Show current status
show_status() {
    log_section "Current Status"
    
    # Git configuration
    echo -e "${BLUE}Git Configuration:${NC}"
    local git_name=$(git config --global user.name 2>/dev/null || echo "Not set")
    local git_email=$(git config --global user.email 2>/dev/null || echo "Not set")
    echo "  Name:  $git_name"
    echo "  Email: $git_email"
    echo
    
    # SSH keys
    echo -e "${BLUE}SSH Keys:${NC}"
    if [[ -d "$SSH_DIR" ]]; then
        local keys=($(find "$SSH_DIR" -name "id_*" -not -name "*.pub" 2>/dev/null || true))
        if [[ ${#keys[@]} -gt 0 ]]; then
            for key in "${keys[@]}"; do
                local key_name=$(basename "$key")
                local key_type=$(ssh-keygen -l -f "$key" 2>/dev/null | awk '{print $4}' || echo "unknown")
                echo "  $key_name ($key_type)"
            done
        else
            echo "  No SSH keys found"
        fi
    else
        echo "  SSH directory does not exist"
    fi
    echo
    
    # Backups
    echo -e "${BLUE}Available Backups:${NC}"
    local backups=($(find "$BACKUP_DIR" -name "ssh-backup-*.tar.gz.gpg" 2>/dev/null || true))
    if [[ ${#backups[@]} -gt 0 ]]; then
        for backup in "${backups[@]}"; do
            local name=$(basename "$backup")
            local size=$(du -h "$backup" | cut -f1)
            echo "  $name ($size)"
        done
    else
        echo "  No backups found"
    fi
}

# Complete setup (all steps)
complete_setup() {
    log_section "Complete SSH & Git Setup"
    echo "This will run all setup steps in sequence."
    echo
    read -p "Continue? (Y/n): " -n 1 -r
    echo
    [[ $REPLY =~ ^[Nn]$ ]] && return 0
    
    echo
    setup_git_config
    echo
    read -p "Press Enter to continue to SSH key generation..."
    
    echo
    generate_ssh_keys
    echo
    read -p "Press Enter to continue to backup..."
    
    echo
    backup_ssh_keys
    
    echo
    log_success "Complete setup finished!"
    echo -e "${GREEN}Next steps:${NC}"
    echo "1. Add your public key to your Git platform"
    echo "2. Test SSH connection: ssh -T git@github.com"
    echo "3. Clone repositories using SSH URLs"
}

# Main function
main() {
    echo "Starting SSH & Git Setup - Log: $LOG_FILE"
    
    while true; do
        show_menu
        get_choice
        echo
        
        case $choice in
            1) setup_git_config ;;
            2) generate_ssh_keys ;;
            3) backup_ssh_keys ;;
            4) restore_ssh_keys ;;
            5) show_status ;;
            6) complete_setup ;;
            7) log_info "Exiting..."; exit 0 ;;
        esac
        
        echo
        read -p "Press Enter to return to main menu..."
    done
}

# Run main function
main "$@" 