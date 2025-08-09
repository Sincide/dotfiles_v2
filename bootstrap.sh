#!/bin/bash
"""
Evil Space Installer Bootstrap
=============================

Smart bootstrap script that detects system state and launches
the appropriate installer (Bash or Python) based on availability.

This script ensures a smooth experience on fresh Arch installations
by automatically installing Python and dependencies as needed.
"""

set -euo pipefail

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly LOG_FILE="${SCRIPT_DIR}/logs/bootstrap_$(date +%Y%m%d_%H%M%S).log"

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly PURPLE='\033[0;35m'
readonly CYAN='\033[0;36m'
readonly WHITE='\033[1;37m'
readonly NC='\033[0m' # No Color

# Ensure logs directory exists
mkdir -p "${SCRIPT_DIR}/logs"

# Enhanced logging
log() {
    local level="$1"
    local msg="$2"
    local timestamp="$(date '+%H:%M:%S')"
    
    case "$level" in
        "INFO")
            echo -e "${CYAN}[${timestamp}] ℹ️  INFO${NC} $msg" | tee -a "$LOG_FILE"
            ;;
        "SUCCESS")
            echo -e "${GREEN}[${timestamp}] ✅ SUCCESS${NC} $msg" | tee -a "$LOG_FILE"
            ;;
        "WARNING")
            echo -e "${YELLOW}[${timestamp}] ⚠️  WARNING${NC} $msg" | tee -a "$LOG_FILE"
            ;;
        "ERROR")
            echo -e "${RED}[${timestamp}] ❌ ERROR${NC} $msg" | tee -a "$LOG_FILE"
            ;;
        "BANNER")
            echo -e "${PURPLE}[${timestamp}] 🚀 $msg${NC}" | tee -a "$LOG_FILE"
            ;;
    esac
}

show_banner() {
    clear
    echo -e "${PURPLE}"
    cat << 'EOF'
    ███████╗██╗   ██╗██╗██╗         ███████╗██████╗  █████╗  ██████╗███████╗
    ██╔════╝██║   ██║██║██║         ██╔════╝██╔══██╗██╔══██╗██╔════╝██╔════╝
    █████╗  ██║   ██║██║██║         ███████╗██████╔╝███████║██║     █████╗  
    ██╔══╝  ╚██╗ ██╔╝██║██║         ╚════██║██╔═══╝ ██╔══██║██║     ██╔══╝  
    ███████╗ ╚████╔╝ ██║███████╗    ███████║██║     ██║  ██║╚██████╗███████╗
    ╚══════╝  ╚═══╝  ╚═╝╚══════╝    ╚══════╝╚═╝     ╚═╝  ╚═╝ ╚═════╝╚══════╝
    
    🌌 INTELLIGENT BOOTSTRAP SYSTEM 💀
    
    Automatically detects your system and launches the optimal installer:
    • Fresh Arch System → Bash installer (reliable & fast)
    • Python Available → Advanced Python installer (AI-powered)
EOF
    echo -e "${NC}\n"
}

check_system_requirements() {
    log "INFO" "Checking system requirements..."
    
    # Check if we're on Arch Linux
    if [[ ! -f /etc/arch-release ]]; then
        log "WARNING" "This system is designed for Arch Linux"
        read -p "Continue anyway? [y/N]: " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log "INFO" "Installation cancelled"
            exit 0
        fi
    fi
    
    # Check if running as root
    if [[ $EUID -eq 0 ]]; then
        log "ERROR" "This script should not be run as root!"
        log "INFO" "Run as regular user with sudo privileges"
        exit 1
    fi
    
    # Check sudo access
    if ! sudo -n true 2>/dev/null; then
        log "INFO" "Sudo access required - please enter password if prompted"
        sudo -v
    fi
    
    # Check internet connection
    log "INFO" "Checking internet connection..."
    if ! ping -c 1 archlinux.org &> /dev/null; then
        log "ERROR" "No internet connection detected"
        log "INFO" "Internet connection required for installation"
        exit 1
    fi
    
    log "SUCCESS" "System requirements check passed"
}

detect_python_availability() {
    log "INFO" "Detecting Python availability..."
    
    # Check for python3
    if command -v python3 &> /dev/null; then
        local python_version=$(python3 --version 2>&1 | cut -d' ' -f2)
        log "SUCCESS" "Python 3 detected: $python_version"
        
        # Check for required packages
        local missing_packages=()
        
        # Check for pip
        if ! python3 -c "import pip" &> /dev/null; then
            missing_packages+=("python-pip")
        fi
        
        # Check for basic packages
        local required_system_packages=("python" "python-pip" "python-setuptools")
        for package in "${required_system_packages[@]}"; do
            if ! pacman -Q "$package" &> /dev/null; then
                missing_packages+=("$package")
            fi
        done
        
        if [[ ${#missing_packages[@]} -gt 0 ]]; then
            log "INFO" "Installing missing Python packages: ${missing_packages[*]}"
            if sudo pacman -S --needed --noconfirm "${missing_packages[@]}"; then
                log "SUCCESS" "Python packages installed successfully"
            else
                log "WARNING" "Failed to install some Python packages, falling back to Bash installer"
                return 1
            fi
        fi
        
        return 0
    else
        log "INFO" "Python 3 not found on system"
        return 1
    fi
}

install_python_if_needed() {
    log "INFO" "Installing Python and essential packages..."
    
    local python_packages=(
        "python"
        "python-pip" 
        "python-setuptools"
        "python-wheel"
    )
    
    # Install Python packages
    if sudo pacman -S --needed --noconfirm "${python_packages[@]}"; then
        log "SUCCESS" "Python installed successfully"
        
        # Verify installation
        if command -v python3 &> /dev/null; then
            local python_version=$(python3 --version 2>&1 | cut -d' ' -f2)
            log "SUCCESS" "Python verification successful: $python_version"
            return 0
        else
            log "ERROR" "Python installation verification failed"
            return 1
        fi
    else
        log "ERROR" "Failed to install Python packages"
        return 1
    fi
}

launch_bash_installer() {
    log "BANNER" "Launching Bash Installer (Reliable & Battle-tested)"
    echo -e "${WHITE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}The Bash installer is perfect for fresh Arch installations and provides:${NC}"
    echo -e "${GREEN}✅ Reliable package installation with progress tracking${NC}"
    echo -e "${GREEN}✅ Complete Hyprland desktop environment setup${NC}"
    echo -e "${GREEN}✅ Dynamic theming system with Material Design 3${NC}"
    echo -e "${GREEN}✅ 397 packages across 6 categories${NC}"
    echo -e "${WHITE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"
    
    local bash_installer="${SCRIPT_DIR}/install.sh"
    
    if [[ -f "$bash_installer" ]]; then
        log "INFO" "Executing bash installer: $bash_installer"
        exec "$bash_installer" "$@"
    else
        log "ERROR" "Bash installer not found: $bash_installer"
        exit 1
    fi
}

launch_python_installer() {
    log "BANNER" "Launching Advanced Python Installer (AI-Powered Excellence)"
    echo -e "${WHITE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}The Python installer represents the pinnacle of installation technology:${NC}"
    echo -e "${GREEN}🧠 AI-powered package recommendations based on hardware${NC}"
    echo -e "${GREEN}🎨 Beautiful TUI with real-time progress and animations${NC}"
    echo -e "${GREEN}🛡️ Enterprise-grade error handling with automatic rollback${NC}"
    echo -e "${GREEN}📊 Advanced package intelligence with AUR integration${NC}"
    echo -e "${GREEN}⚡ Real-time monitoring with ETA predictions${NC}"
    echo -e "${WHITE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"
    
    local python_installer="${SCRIPT_DIR}/install_advanced.py"
    
    if [[ -f "$python_installer" ]]; then
        log "INFO" "Executing Python installer: $python_installer"
        
        # Make sure it's executable
        chmod +x "$python_installer"
        
        # Launch Python installer with all arguments
        exec "$python_installer" "$@"
    else
        log "ERROR" "Python installer not found: $python_installer"
        log "INFO" "Falling back to Bash installer..."
        launch_bash_installer "$@"
    fi
}

offer_installer_choice() {
    echo -e "${WHITE}🤖 INSTALLER SELECTION 🤖${NC}\n"
    echo -e "${YELLOW}Both installers are available on your system!${NC}"
    echo -e "${BLUE}Choose your preferred installation experience:${NC}\n"
    
    echo -e "${GREEN}1) 🚀 Advanced Python Installer${NC} ${CYAN}(Recommended)${NC}"
    echo -e "   • AI-powered recommendations"
    echo -e "   • Beautiful TUI interface"  
    echo -e "   • Enterprise error handling"
    echo -e "   • Real-time progress monitoring"
    echo ""
    echo -e "${GREEN}2) 🛠️  Reliable Bash Installer${NC} ${CYAN}(Battle-tested)${NC}"
    echo -e "   • Proven stability"
    echo -e "   • Fast installation"
    echo -e "   • Comprehensive package coverage"
    echo -e "   • Minimal dependencies"
    echo ""
    echo -e "${GREEN}3) 🔍 System Analysis Only${NC} ${CYAN}(Python)${NC}"
    echo -e "   • Analyze your hardware"
    echo -e "   • Get package recommendations" 
    echo -e "   • No installation performed"
    echo ""
    
    while true; do
        read -p "Enter your choice [1-3]: " -n 1 -r choice
        echo
        
        case $choice in
            1)
                log "INFO" "User selected: Advanced Python Installer"
                launch_python_installer "$@"
                break
                ;;
            2)
                log "INFO" "User selected: Reliable Bash Installer"
                launch_bash_installer "$@"
                break
                ;;
            3)
                log "INFO" "User selected: System Analysis Only"
                launch_python_installer --analyze
                break
                ;;
            *)
                echo -e "${RED}Invalid choice. Please enter 1, 2, or 3.${NC}"
                ;;
        esac
    done
}

main() {
    show_banner
    
    # Parse arguments to see if user has specific preferences
    local force_bash=false
    local force_python=false
    local install_python=false
    
    for arg in "$@"; do
        case $arg in
            --bash)
                force_bash=true
                ;;
            --python)
                force_python=true
                ;;
            --install-python)
                install_python=true
                ;;
        esac
    done
    
    # System requirements check
    check_system_requirements
    
    # Handle forced choices
    if [[ "$force_bash" == "true" ]]; then
        log "INFO" "Forced Bash installer mode"
        launch_bash_installer "$@"
        return
    fi
    
    if [[ "$force_python" == "true" ]] || [[ "$install_python" == "true" ]]; then
        log "INFO" "Forced Python installer mode"
        if ! detect_python_availability; then
            if [[ "$install_python" == "true" ]]; then
                install_python_if_needed
            else
                log "ERROR" "Python not available and --install-python not specified"
                exit 1
            fi
        fi
        launch_python_installer "$@"
        return
    fi
    
    # Intelligent installer detection
    log "INFO" "Performing intelligent installer detection..."
    
    if detect_python_availability; then
        # Python is available - offer choice or auto-select
        log "SUCCESS" "Python environment is ready for advanced installer"
        
        # Check if this is a non-interactive environment
        if [[ -t 0 ]] && [[ -t 1 ]]; then
            # Interactive environment - offer choice
            offer_installer_choice "$@"
        else
            # Non-interactive environment - default to Python
            log "INFO" "Non-interactive environment detected, using Python installer"
            launch_python_installer "$@"
        fi
    else
        # Python not available - try to install it or fall back to bash
        log "INFO" "Python not available - attempting installation..."
        
        if install_python_if_needed; then
            log "SUCCESS" "Python installed successfully!"
            echo -e "\n${GREEN}🎉 Python is now available! You can now use the advanced installer.${NC}"
            echo -e "${BLUE}Launching advanced Python installer...${NC}\n"
            launch_python_installer "$@"
        else
            log "INFO" "Python installation failed or not desired - using Bash installer"
            launch_bash_installer "$@"
        fi
    fi
}

# Help function
show_help() {
    cat << EOF
Evil Space Bootstrap Script

USAGE:
    $0 [OPTIONS]

OPTIONS:
    --bash              Force Bash installer (reliable, battle-tested)
    --python            Force Python installer (advanced, AI-powered) 
    --install-python    Install Python if missing and use Python installer
    --help              Show this help message

AUTOMATIC DETECTION:
    The bootstrap script automatically detects your system capabilities:
    • Fresh system without Python → Bash installer
    • Python available → Choice between both installers
    • Non-interactive → Python installer (if available)

EXAMPLES:
    $0                  # Automatic detection and installer selection
    $0 --bash           # Force reliable Bash installer
    $0 --python         # Force advanced Python installer  
    $0 --install-python # Install Python and use advanced installer

INSTALLER FEATURES:

Bash Installer (Reliable):
    ✅ Battle-tested stability
    ✅ Fast installation process  
    ✅ 397 packages across 6 categories
    ✅ Complete Hyprland setup
    ✅ Dynamic theming system

Python Installer (Advanced):
    🧠 AI-powered recommendations
    🎨 Beautiful TUI interface
    🛡️ Enterprise error handling
    📊 AUR integration
    ⚡ Real-time monitoring
    🔄 Automatic rollback

EOF
}

# Handle help argument
for arg in "$@"; do
    if [[ "$arg" == "--help" ]] || [[ "$arg" == "-h" ]]; then
        show_help
        exit 0
    fi
done

# Run main function
main "$@"