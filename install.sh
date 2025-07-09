#!/bin/bash

# Evil Space Dotfiles - Bootstrap Installation Script
# Comprehensive setup for the refactored dotfiles structure

set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/bootstrap_$(date +%Y%m%d_%H%M%S).log"

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[0;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly PURPLE='\033[0;35m'
readonly NC='\033[0m' # No Color

# Initialize logging
mkdir -p "$LOG_DIR"

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1" | tee -a "$LOG_FILE"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1" | tee -a "$LOG_FILE"
}

log_section() {
    echo -e "\n${PURPLE}=== $1 ===${NC}" | tee -a "$LOG_FILE"
}

# Show banner
show_banner() {
    echo -e "${CYAN}"
    cat << 'EOF'
 _____     _ _   _____                       
|   __|_ _|_| | |   __|___ ___ ___ ___       
|   __|  _| | | |__   | . | .'|  _| -_|      
|_____|_| |_|_| |_____|  _|__,|___|___|      
                      |_|                   
  ____        _      __  _ _              
 |    \  ___ | |_   |  ||_| |___ ___      
 |  |  || . ||  _|  |  _|| | | -_|_ -|     
 |____/ |___||_|    |_| |_|_|___|___|     
                                          
EOF
    echo -e "${NC}"
    echo -e "${CYAN}🌌 Evil Space Dotfiles - Refactored & Organized${NC}"
    echo -e "${CYAN}📁 New modular structure for better maintainability${NC}"
    echo
}

# Show directory structure
show_structure() {
    log_section "New Directory Structure"
    echo -e "${CYAN}dotfiles/${NC}"
    echo -e "${CYAN}├── config/${NC}            # All configuration files organized by purpose"
    echo -e "${CYAN}│   ├── shell/${NC}         # Shell configurations (fish)"
    echo -e "${CYAN}│   ├── editors/${NC}       # Editors (nvim, kitty)"
    echo -e "${CYAN}│   ├── ui/${NC}            # UI components (waybar, dunst, fuzzel)"
    echo -e "${CYAN}│   ├── themes/${NC}        # Theming system (matugen, GTK)"
    echo -e "${CYAN}│   └── wm/${NC}            # Window manager (hyprland)"
    echo -e "${CYAN}├── apps/${NC}              # Application-specific configs"
    echo -e "${CYAN}├── scripts/${NC}           # All automation scripts"
    echo -e "${CYAN}├── assets/${NC}            # Static resources (wallpapers)"
    echo -e "${CYAN}├── docs/${NC}              # Documentation"
    echo -e "${CYAN}└── install.sh${NC}         # This bootstrap script"
    echo
}

# Check system requirements
check_requirements() {
    log_section "System Requirements Check"
    
    # Check if running on Arch Linux
    if [[ ! -f /etc/arch-release ]]; then
        log_error "This dotfiles setup is designed for Arch Linux"
        log_error "Please adapt the setup scripts for your distribution"
        exit 1
    fi
    log_success "Running on Arch Linux"
    
    # Check if running as regular user
    if [[ $EUID -eq 0 ]]; then
        log_error "This script should not be run as root"
        exit 1
    fi
    log_success "Running as regular user"
    
    # Check basic requirements
    local required_tools=("git" "curl" "wget")
    for tool in "${required_tools[@]}"; do
        if command -v "$tool" >/dev/null 2>&1; then
            log_success "$tool is installed"
        else
            log_error "$tool is required but not installed"
            exit 1
        fi
    done
}

# Show installation options
show_menu() {
    log_section "Installation Options"
    echo -e "${YELLOW}Choose your installation type:${NC}"
    echo
    echo -e "${CYAN}1.${NC} 🚀 Quick Start    - Essential setup (15-30 minutes)"
    echo -e "${CYAN}2.${NC} 🌟 Full Install   - Complete environment (45-90 minutes)"
    echo -e "${CYAN}3.${NC} 🔧 Custom Install - Choose specific components"
    echo -e "${CYAN}4.${NC} 📖 Show Documentation"
    echo -e "${CYAN}5.${NC} 🔄 Update Existing Installation"
    echo -e "${CYAN}6.${NC} ❌ Exit"
    echo
}

# Quick start installation
quick_start() {
    log_section "Quick Start Installation"
    log_info "Installing essential components for immediate use..."
    
    # Run essential setup scripts
    "$DOTFILES_DIR/scripts/setup/01-prerequisites.sh" --yes
    "$DOTFILES_DIR/scripts/setup/02-setup-chaotic-aur.sh" --yes
    "$DOTFILES_DIR/scripts/setup/03-install-packages.sh" --yes --no-gaming --no-optional --no-multimedia
    "$DOTFILES_DIR/scripts/setup/04-deploy-dotfiles.sh" --yes
    "$DOTFILES_DIR/scripts/setup/05-setup-theming.sh" --yes
    
    # Set fish as default shell
    log_section "Setting Up Fish Shell"
    if command -v fish >/dev/null 2>&1; then
        log_info "Setting fish as default shell..."
        if chsh -s "$(which fish)"; then
            log_success "Fish shell set as default"
            log_info "Fish configuration deployed to ~/.config/fish/"
        else
            log_warning "Failed to set fish as default shell - you may need to run: chsh -s \$(which fish)"
        fi
    else
        log_warning "Fish shell not found - it should be installed but may need a reload"
    fi
    
    log_success "Quick start installation completed!"
    log_info "You can now log out and log back in to use Hyprland with Fish shell"
    log_info "Run '$0' again to install additional components"
}

# Full installation
full_install() {
    log_section "Full Installation"
    log_info "Installing complete Evil Space environment..."
    
    # Run complete installation
    "$DOTFILES_DIR/scripts/setup/00-complete-installation.sh" --yes
    
    log_success "Full installation completed!"
    log_info "Your Evil Space environment is ready!"
    log_info "Reboot your system and log in to Hyprland"
}

# Custom installation
custom_install() {
    log_section "Custom Installation"
    log_info "Choose specific components to install..."
    
    echo -e "${YELLOW}Available components:${NC}"
    echo -e "${CYAN}1.${NC} Prerequisites & System Setup"
    echo -e "${CYAN}2.${NC} Package Installation"
    echo -e "${CYAN}3.${NC} Dotfiles Deployment"
    echo -e "${CYAN}4.${NC} Theming System"
    echo -e "${CYAN}5.${NC} AI Integration (Ollama)"
    echo -e "${CYAN}6.${NC} Dashboard & Monitoring (included in full install)"
    echo -e "${CYAN}7.${NC} Media & Storage Setup (included in full install)"
    echo -e "${CYAN}8.${NC} Back to Main Menu"
    echo
    
    read -p "Select component (1-8): " choice
    
    case $choice in
        1) "$DOTFILES_DIR/scripts/setup/01-prerequisites.sh" ;;
        2) "$DOTFILES_DIR/scripts/setup/03-install-packages.sh" ;;
        3) "$DOTFILES_DIR/scripts/setup/04-deploy-dotfiles.sh" ;;
        4) "$DOTFILES_DIR/scripts/setup/05-setup-theming.sh" ;;
        5) "$DOTFILES_DIR/scripts/setup/08-setup-ollama.sh" ;;
        6) log_info "Dashboard is included in full installation" ;;
        7) log_info "Media setup is included in full installation" ;;
        8) return ;;
        *) log_error "Invalid choice"; custom_install ;;
    esac
}

# Show documentation
show_documentation() {
    log_section "Documentation"
    echo -e "${CYAN}📖 Available Documentation:${NC}"
    echo
    echo -e "${CYAN}Main Documentation:${NC}"
    echo -e "• README.md - Overview and quick start"
    echo -e "• docs/ARCHITECTURE.md - System architecture"
    echo -e "• docs/DYNAMIC_THEMES.md - Theming system"
    echo
    echo -e "${CYAN}Configuration Structure:${NC}"
    echo -e "• config/shell/fish/ - Shell configuration"
    echo -e "• config/editors/ - Neovim and Kitty setup"
    echo -e "• config/ui/ - Waybar, Dunst, Fuzzel configs"
    echo -e "• config/themes/ - Matugen and GTK theming"
    echo -e "• config/wm/hypr/ - Hyprland window manager"
    echo
    echo -e "${CYAN}Scripts:${NC}"
    echo -e "• scripts/setup/ - Installation scripts"
    echo -e "• scripts/theming/ - Theme management"
    echo -e "• scripts/ai/ - AI integration tools"
    echo
    read -p "Press Enter to return to main menu..."
}

# Update existing installation
update_installation() {
    log_section "Update Installation"
    log_info "Updating existing Evil Space installation..."
    
    # Pull latest changes
    if git -C "$DOTFILES_DIR" pull origin main; then
        log_success "Pulled latest changes from repository"
    else
        log_warning "Could not pull latest changes"
    fi
    
    # Re-deploy configurations
    "$DOTFILES_DIR/scripts/setup/04-deploy-dotfiles.sh" --force --yes
    
    # Update theming
    "$DOTFILES_DIR/scripts/setup/05-setup-theming.sh" --yes
    
    log_success "Installation updated successfully!"
}

# Main installation loop
main() {
    show_banner
    show_structure
    check_requirements
    
    while true; do
        show_menu
        read -p "Enter your choice (1-6): " choice
        
        case $choice in
            1) quick_start; break ;;
            2) full_install; break ;;
            3) custom_install ;;
            4) show_documentation ;;
            5) update_installation; break ;;
            6) log_info "Exiting installer"; exit 0 ;;
            *) log_error "Invalid choice. Please select 1-6." ;;
        esac
        
        echo
    done
    
    log_section "Installation Complete"
    log_success "Evil Space dotfiles installation finished!"
    log_info "Log file: $LOG_FILE"
    
    if [[ $choice -eq 1 || $choice -eq 2 ]]; then
        echo
        echo -e "${CYAN}🚀 Next Steps:${NC}"
        echo -e "1. ${YELLOW}Reboot your system${NC}"
        echo -e "2. ${YELLOW}Log in to Hyprland${NC}"
        echo -e "3. ${YELLOW}Press Super+D to open the launcher${NC}"
        echo -e "4. ${YELLOW}Change wallpaper to see dynamic theming${NC}"
        echo
        echo -e "${CYAN}🎨 Theming:${NC}"
        echo -e "• Use the wallpaper manager: ${YELLOW}Super+W${NC}"
        echo -e "• Manual theme switching: ${YELLOW}theme${NC}"
        echo
        echo -e "${CYAN}📊 Dashboard:${NC}"
        echo -e "• Start dashboard: ${YELLOW}fish ~/dotfiles/apps/dashboard/start_dashboard.fish${NC}"
        echo -e "• Access at: ${YELLOW}http://localhost:8080${NC}"
        echo
        echo -e "${CYAN}🤖 AI Tools:${NC}"
        echo -e "• AI health check: ${YELLOW}ai${NC}"
        echo -e "• Git with AI: ${YELLOW}dots${NC}"
        echo
    fi
}

# Run main function
main "$@" 