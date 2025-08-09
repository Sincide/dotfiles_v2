#!/bin/bash
#
# Evil Space Dotfiles - One-Command Installation
# Complete Arch Linux + Hyprland desktop environment setup
#

set -euo pipefail

readonly SCRIPT_NAME="Evil Space Installer"
readonly DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/install_$(date +%Y%m%d_%H%M%S).log"
readonly SETUP_DIR="${DOTFILES_DIR}/scripts/setup"

# Installation flags
MINIMAL=false
YES_TO_ALL=false
DRY_RUN=false
VERBOSE=false

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly PURPLE='\033[0;35m'
readonly CYAN='\033[0;36m'
readonly WHITE='\033[1;37m'
readonly NC='\033[0m' # No Color

# Ensure log directory exists
mkdir -p "$LOG_DIR"

# Enhanced logging functions
log() {
    local level="$1"
    local msg="$2"
    local timestamp="$(date '+%H:%M:%S')"
    
    case "$level" in
        "INFO")
            echo -e "${CYAN}[${timestamp}] INFO${NC} $msg" | tee -a "$LOG_FILE"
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
        "SECTION")
            echo -e "\n${PURPLE}[${timestamp}] 🚀 === $msg ===${NC}" | tee -a "$LOG_FILE"
            ;;
        "STEP")
            echo -e "${BLUE}[${timestamp}] 🔧 $msg${NC}" | tee -a "$LOG_FILE"
            ;;
    esac
}

# Show installation banner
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
    
    🌌 ARCH LINUX + HYPRLAND DOTFILES 💀
    
    Complete automation for the digital void
    Sophisticated desktop environment with:
    
    ⚡ Dynamic Material Design 3 theming
    🎮 AMD GPU monitoring & optimization  
    🤖 Local AI integration (Ollama)
    📊 Real-time system dashboard
    🚀 397 packages across 6 categories
    
EOF
    echo -e "${NC}"
}

# Show installation options
show_options() {
    echo -e "${WHITE}Installation Options:${NC}"
    echo "  🚀 Full Installation    - Complete desktop environment (recommended)"
    echo "  ⚡ Minimal Installation - Essential components only"
    echo "  👀 Dry Run             - Preview what will be installed"
    echo ""
    echo -e "${WHITE}Features:${NC}"
    echo "  • Hyprland wayland compositor with 10+ config modules"
    echo "  • Dual waybar system (controls + AMD GPU monitoring)"
    echo "  • Dynamic theming that adapts to any wallpaper"
    echo "  • AI-powered git automation with local LLMs"
    echo "  • Web dashboard for system monitoring"
    echo "  • Zero-intervention setup from fresh Arch installation"
    echo ""
}

# Parse command line arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --minimal|-m)
                MINIMAL=true
                log "INFO" "Minimal installation mode enabled"
                shift
                ;;
            --yes|-y)
                YES_TO_ALL=true
                log "INFO" "Auto-confirmation enabled"
                shift
                ;;
            --dry-run|-d)
                DRY_RUN=true
                log "INFO" "Dry run mode enabled"
                shift
                ;;
            --verbose|-v)
                VERBOSE=true
                log "INFO" "Verbose mode enabled"
                shift
                ;;
            --help|-h)
                show_help
                exit 0
                ;;
            *)
                log "ERROR" "Unknown option: $1"
                show_help
                exit 1
                ;;
        esac
    done
}

show_help() {
    cat << EOF
Evil Space Dotfiles - One-Command Installation

USAGE:
    ./install.sh [OPTIONS]

OPTIONS:
    -m, --minimal     Install only essential components
    -y, --yes         Auto-confirm all prompts
    -d, --dry-run     Preview installation without changes
    -v, --verbose     Show detailed output (interactive prompts visible)
    -h, --help        Show this help message

EXAMPLES:
    ./install.sh                    # Automated full installation (--yes implied)
    ./install.sh --verbose          # Interactive installation with visible prompts
    ./install.sh --minimal          # Automated minimal installation
    ./install.sh --dry-run          # Preview what will be installed

NOTE:
    By default, --yes is automatically enabled in non-verbose mode to prevent
    hanging on hidden confirmation prompts. Use --verbose for interactive mode.

EOF
}

# Check system requirements
check_requirements() {
    log "SECTION" "System Requirements Check"
    
    # Check if running as root
    if [[ $EUID -eq 0 ]]; then
        log "ERROR" "This script should not be run as root!"
        log "INFO" "Run as regular user with sudo privileges"
        exit 1
    fi
    
    # Check if running on Arch Linux
    if [[ ! -f /etc/arch-release ]]; then
        log "WARNING" "This script is designed for Arch Linux"
        if [[ "$YES_TO_ALL" == "false" ]]; then
            read -p "Continue anyway? [y/N]: " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                log "INFO" "Installation cancelled"
                exit 0
            fi
        fi
    fi
    
    # Check internet connection
    log "STEP" "Checking internet connection..."
    if ! ping -c 1 archlinux.org &> /dev/null; then
        log "ERROR" "No internet connection detected"
        log "INFO" "Internet connection required for package installation"
        exit 1
    fi
    log "SUCCESS" "Internet connection verified"
    
    # Check sudo privileges
    log "STEP" "Verifying sudo privileges..."
    if ! sudo -n true 2>/dev/null; then
        log "INFO" "Sudo access required - please enter password if prompted"
        sudo -v
    fi
    log "SUCCESS" "Sudo privileges verified"
    
    # Check available disk space (at least 4GB)
    local available_space
    available_space=$(df / | awk 'NR==2 {print $4}')
    local required_space=$((4 * 1024 * 1024)) # 4GB in KB
    
    if [[ $available_space -lt $required_space ]]; then
        log "WARNING" "Low disk space: $(($available_space / 1024 / 1024))GB available, 4GB recommended"
        if [[ "$YES_TO_ALL" == "false" ]]; then
            read -p "Continue with limited space? [y/N]: " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                log "INFO" "Installation cancelled due to disk space"
                exit 0
            fi
        fi
    else
        log "SUCCESS" "Sufficient disk space available: $(($available_space / 1024 / 1024))GB"
    fi
}

# Progress spinner function
show_spinner() {
    local pid=$1
    local message="$2"
    local spinner=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local i=0
    
    while kill -0 $pid 2>/dev/null; do
        printf "\r${BLUE}[$(date '+%H:%M:%S')] 🔄 %s ${spinner[i]}${NC}" "$message"
        i=$(((i + 1) % ${#spinner[@]}))
        sleep 0.1
    done
    printf "\r"
}

# Run installation phase safely with progress indication
run_phase() {
    local script="$1"
    local description="$2"
    local phase_num="$3"
    local total_phases="$4"
    
    log "SECTION" "Phase $phase_num/$total_phases: $description"
    
    local script_path="$SETUP_DIR/$script"
    
    if [[ ! -f "$script_path" ]]; then
        log "ERROR" "Installation script not found: $script"
        return 1
    fi
    
    if [[ ! -x "$script_path" ]]; then
        chmod +x "$script_path"
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log "INFO" "[DRY RUN] Would execute: $script ($description)"
        return 0
    fi
    
    # Build script arguments - always pass --yes in non-verbose mode
    local script_args=()
    if [[ "$YES_TO_ALL" == "true" ]] || [[ "$VERBOSE" == "false" ]]; then
        script_args+=("--yes")
    fi
    [[ "$MINIMAL" == "true" ]] && script_args+=("--minimal")
    
    # Execute with progress tracking
    log "STEP" "Executing: $script"
    local start_time=$SECONDS
    
    if [[ "$VERBOSE" == "true" ]]; then
        # Show output directly for verbose mode
        "$script_path" "${script_args[@]}"
        local exit_code=$?
    else
        # Show enhanced progress for package-installing scripts
        case "$script" in
            "09-setup-virt-manager.sh"|"19-setup-dashboard.sh")
                printf "${BLUE}[$(date '+%H:%M:%S')] 🔄 Running: %s...${NC}\n" "$description"
                printf "${YELLOW}💡 Installing additional packages for this component...${NC}\n"
                "$script_path" "${script_args[@]}" >> "$LOG_FILE" 2>&1 &
                local script_pid=$!
                
                # Enhanced spinner with progress tracking for package-installing scripts
                local elapsed=0
                local spinner=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
                local i=0
                local current_pkg=""
                local current_count=0
                local total_count=0
                local current_category=""
                
                while kill -0 $script_pid 2>/dev/null; do
                    elapsed=$((SECONDS - start_time))
                    local minutes=$((elapsed / 60))
                    local seconds=$((elapsed % 60))
                    
                    # Try to read latest progress from log file
                    if [[ -f "$LOG_FILE" ]]; then
                        local latest_progress
                        latest_progress=$(grep "PROGRESS:" "$LOG_FILE" | tail -1 2>/dev/null || echo "")
                        
                        if [[ -n "$latest_progress" ]]; then
                            # Parse: PROGRESS:count:total:package:category
                            IFS=':' read -r _ current_count total_count current_pkg current_category <<< "$latest_progress"
                        fi
                    fi
                    
                    # Display enhanced progress information
                    printf "\r${BLUE}[$(date '+%H:%M:%S')] 🔄 Installing $description packages... ${spinner[i]} [${minutes}m ${seconds}s elapsed]${NC}"
                    if [[ -n "$current_pkg" && $current_count -gt 0 ]]; then
                        printf "\n${YELLOW}           📥 Package ${current_count}/${total_count}: ${current_pkg}${NC}"
                        printf "\033[1A"
                    fi
                    
                    i=$(((i + 1) % ${#spinner[@]}))
                    sleep 1
                done
                printf "\r\033[K"
                if [[ -n "$current_pkg" ]]; then
                    printf "\033[1B\033[K"
                    printf "\033[1A"
                fi
                
                wait $script_pid
                local exit_code=$?
                ;;
            "08-setup-ollama.sh")
                printf "${BLUE}[$(date '+%H:%M:%S')] 🔄 Running: %s...${NC}\n" "$description"
                printf "${YELLOW}💡 Installing Ollama AI platform and downloading models...${NC}\n"
                printf "${YELLOW}   This can take 15-45 minutes for AI model downloads (1-7GB each)${NC}\n"
                printf "${YELLOW}   The script will show progress - please be patient during downloads!${NC}\n"
                "$script_path" "${script_args[@]}" >> "$LOG_FILE" 2>&1 &
                local script_pid=$!
                
                # Enhanced spinner for Ollama with longer timeout awareness
                local elapsed=0
                local spinner=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
                local i=0
                
                while kill -0 $script_pid 2>/dev/null; do
                    elapsed=$((SECONDS - start_time))
                    local minutes=$((elapsed / 60))
                    local seconds=$((elapsed % 60))
                    
                    printf "\r${BLUE}[$(date '+%H:%M:%S')] 🤖 Installing $description... ${spinner[i]} [${minutes}m ${seconds}s elapsed]${NC}"
                    if [[ $minutes -gt 5 ]]; then
                        printf "\n${YELLOW}           📥 Still working... AI models are large downloads (be patient!)${NC}"
                        printf "\033[1A"
                    fi
                    
                    i=$(((i + 1) % ${#spinner[@]}))
                    sleep 2  # Slower updates for long-running operations
                done
                printf "\r\033[K"
                if [[ $minutes -gt 5 ]]; then
                    printf "\033[1B\033[K"
                    printf "\033[1A"
                fi
                
                wait $script_pid
                local exit_code=$?
                ;;
            *)
                # Regular spinner for non-package scripts
                printf "${BLUE}[$(date '+%H:%M:%S')] 🔄 Running: %s...${NC}\n" "$description"
                "$script_path" "${script_args[@]}" >> "$LOG_FILE" 2>&1 &
                local script_pid=$!
                show_spinner $script_pid "Processing $description"
                wait $script_pid
                local exit_code=$?
                ;;
        esac
    fi
    
    local duration=$((SECONDS - start_time))
    
    if [[ $exit_code -eq 0 ]]; then
        log "SUCCESS" "Phase completed in ${duration}s: $description"
        return 0
    else
        log "ERROR" "Phase failed after ${duration}s: $description (exit code: $exit_code)"
        log "INFO" "Check log file for details: $LOG_FILE"
        return 1
    fi
}

# Show overall progress
show_progress() {
    local current_phase=$1
    local total_phases=$2
    local phase_name="$3"
    
    local progress=$((current_phase * 100 / total_phases))
    local bar_length=30
    local filled_length=$((progress * bar_length / 100))
    
    printf "\n${WHITE}╭─────────────────────────────────────────────────────────────╮${NC}\n"
    printf "${WHITE}│${NC} ${PURPLE}Overall Progress:${NC} ${progress}%% ${WHITE}│${NC} Phase ${current_phase}/${total_phases}: ${phase_name}\n"
    printf "${WHITE}│${NC} ["
    
    for ((i=0; i<bar_length; i++)); do
        if [[ $i -lt $filled_length ]]; then
            printf "${GREEN}█${NC}"
        else
            printf "${WHITE}░${NC}"
        fi
    done
    
    printf "] ${WHITE}│${NC}\n"
    printf "${WHITE}╰─────────────────────────────────────────────────────────────╯${NC}\n\n"
}

# Main installation phases
run_installation() {
    local total_phases=6
    local start_time=$SECONDS
    
    log "SECTION" "Starting Evil Space Installation"
    log "INFO" "Mode: $([ "$MINIMAL" == "true" ] && echo "Minimal" || echo "Full")"
    log "INFO" "Log file: $LOG_FILE"
    echo ""
    
    # Phase 1: Prerequisites
    show_progress 1 $total_phases "System Prerequisites"
    run_phase "01-prerequisites.sh" "System Prerequisites" 1 $total_phases || return 1
    run_phase "02-setup-chaotic-aur.sh" "Chaotic AUR Repository" 1 $total_phases || return 1
    
    # Phase 2: Package installation (with enhanced progress tracking)
    show_progress 2 $total_phases "Package Installation"
    local package_args=()
    # Always pass --yes for package installation to avoid hanging on prompts
    if [[ "$YES_TO_ALL" == "true" ]] || [[ "$VERBOSE" == "false" ]]; then
        package_args+=("--yes")
    fi
    if [[ "$MINIMAL" == "true" ]]; then
        package_args+=("--no-gaming" "--no-optional" "--no-multimedia")
    fi
    
    log "SECTION" "Phase 2/$total_phases: Package Installation"
    log "STEP" "Installing $([ "$MINIMAL" == "true" ] && echo "~200" || echo "397") packages"
    log "INFO" "This is typically the longest phase (15-45 minutes depending on internet speed)"
    
    if [[ "$DRY_RUN" == "false" ]]; then
        local start_time=$SECONDS
        if [[ "$VERBOSE" == "true" ]]; then
            "$SETUP_DIR/03-install-packages.sh" "${package_args[@]}"
            local exit_code=$?
        else
            # Show enhanced progress for package installation
            printf "${BLUE}[$(date '+%H:%M:%S')] 📦 Installing packages (this may take 15-45 minutes)...${NC}\n"
            printf "${YELLOW}💡 Package installation in progress - this is the longest phase, please be patient!${NC}\n"
            printf "${YELLOW}   The spinner shows it's working. Avoid Ctrl+C - let it complete.${NC}\n"
            
            "$SETUP_DIR/03-install-packages.sh" "${package_args[@]}" >> "$LOG_FILE" 2>&1 &
            local pkg_pid=$!
            
            # Enhanced spinner with package progress tracking
            local elapsed=0
            local spinner=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
            local i=0
            local current_pkg=""
            local current_count=0
            local total_count=0
            local current_category=""
            local progress_percent=0
            
            while kill -0 $pkg_pid 2>/dev/null; do
                elapsed=$((SECONDS - start_time))
                local minutes=$((elapsed / 60))
                local seconds=$((elapsed % 60))
                
                # Try to read latest progress from log file
                if [[ -f "$LOG_FILE" ]]; then
                    local latest_progress
                    latest_progress=$(grep "PROGRESS:" "$LOG_FILE" | tail -1 2>/dev/null || echo "")
                    
                    if [[ -n "$latest_progress" ]]; then
                        # Parse: PROGRESS:count:total:package:category
                        IFS=':' read -r _ current_count total_count current_pkg current_category <<< "$latest_progress"
                        if [[ $total_count -gt 0 ]]; then
                            progress_percent=$(( (current_count * 100) / total_count ))
                        fi
                    fi
                fi
                
                # Display enhanced progress information
                printf "\r${BLUE}[$(date '+%H:%M:%S')] 📦 Installing packages... ${spinner[i]} [${minutes}m ${seconds}s elapsed]${NC}"
                if [[ -n "$current_pkg" && $current_count -gt 0 ]]; then
                    printf "\n${YELLOW}           📥 Package ${current_count}/${total_count}: ${current_pkg} (${current_category}) - ${progress_percent}%%${NC}"
                    # Move cursor back up to overwrite on next iteration
                    printf "\033[1A"
                fi
                
                i=$(((i + 1) % ${#spinner[@]}))
                sleep 1
            done
            printf "\r\033[K"  # Clear the line
            if [[ -n "$current_pkg" ]]; then
                printf "\033[1B\033[K"  # Clear the package info line too
                printf "\033[1A"
            fi
            
            wait $pkg_pid
            local exit_code=$?
        fi
        
        local duration=$((SECONDS - start_time))
        if [[ $exit_code -eq 0 ]]; then
            log "SUCCESS" "Package installation completed in $((duration / 60))m $((duration % 60))s"
        else
            log "ERROR" "Package installation failed after $((duration / 60))m $((duration % 60))s"
            return 1
        fi
    else
        log "INFO" "[DRY RUN] Would install $([ "$MINIMAL" == "true" ] && echo "~200" || echo "397") packages"
    fi
    
    # Phase 3: Configuration deployment
    show_progress 3 $total_phases "Configuration Deployment"
    run_phase "04-deploy-dotfiles.sh" "Dotfiles Deployment" 3 $total_phases || return 1
    run_phase "05-setup-theming.sh" "Theming System" 3 $total_phases || return 1
    
    # Phase 4: Services and optimization (conditional)
    show_progress 4 $total_phases "Services & Optimization"
    if [[ "$MINIMAL" == "false" ]]; then
        run_phase "08-setup-ollama.sh" "AI Platform (Ollama)" 4 $total_phases
        run_phase "09-setup-virt-manager.sh" "Virtualization" 4 $total_phases
    else
        log "INFO" "Skipping AI and virtualization setup (minimal mode)"
    fi
    
    # Phase 5: User configuration
    show_progress 5 $total_phases "User Configuration"
    run_phase "13-setup-user-groups.sh" "User Groups" 5 $total_phases || return 1
    run_phase "14-setup-services.sh" "System Services" 5 $total_phases || return 1
    
    # Phase 6: Final setup
    show_progress 6 $total_phases "Final Setup"
    if [[ "$MINIMAL" == "false" ]]; then
        run_phase "19-setup-dashboard.sh" "Web Dashboard" 6 $total_phases
    else
        log "INFO" "Skipping web dashboard setup (minimal mode)"
    fi
    
    # Show completion
    printf "\n${WHITE}╭─────────────────────────────────────────────────────────────╮${NC}\n"
    printf "${WHITE}│${NC} ${GREEN}Installation Complete! 🎉${NC}                               ${WHITE}│${NC}\n"
    printf "${WHITE}│${NC} ["
    for ((i=0; i<30; i++)); do
        printf "${GREEN}█${NC}"
    done
    printf "] 100%% ${WHITE}│${NC}\n"
    printf "${WHITE}╰─────────────────────────────────────────────────────────────╯${NC}\n\n"
    
    local total_time=$((SECONDS - start_time))
    log "SUCCESS" "All phases completed in $((total_time / 60))m $((total_time % 60))s"
}

# Show installation summary
show_summary() {
    log "SECTION" "Installation Complete! 🎉"
    
    local total_time=$((SECONDS / 60))
    
    echo -e "\n${GREEN}🌌 Evil Space dotfiles installed successfully! 💀${NC}"
    echo -e "${WHITE}Total time: ${total_time} minutes${NC}"
    echo ""
    echo -e "${WHITE}What's installed:${NC}"
    echo "  ✅ Hyprland wayland compositor"
    echo "  ✅ Dual waybar system with AMD GPU monitoring"
    echo "  ✅ Dynamic Material Design 3 theming"
    if [[ "$MINIMAL" == "false" ]]; then
        echo "  ✅ Local AI platform (Ollama)"
        echo "  ✅ Virtualization support"
        echo "  ✅ Web monitoring dashboard"
    fi
    echo ""
    echo -e "${WHITE}Next steps:${NC}"
    echo "  1. ${CYAN}logout${NC} and login again (for group changes)"
    echo "  2. Start Hyprland: ${CYAN}Hyprland${NC}"
    echo "  3. Set wallpaper: ${CYAN}Super + W${NC}"
    echo "  4. Launch dashboard: ${CYAN}dashboard${NC}"
    echo "  5. Check services: ${CYAN}systemctl --user status${NC}"
    echo ""
    echo -e "${WHITE}Useful commands:${NC}"
    echo "  ${CYAN}dashboard${NC}         - Web monitoring interface"
    echo "  ${CYAN}wallpaper-manager${NC} - Interactive wallpaper selector"
    echo "  ${CYAN}theme-space${NC}       - Apply space theme"
    echo "  ${CYAN}groups_info check${NC} - Verify user groups"
    echo ""
    echo -e "${GREEN}Welcome to the void! 🚀${NC}"
    echo -e "Full log: ${LOG_FILE}"
}

# Failure recovery
handle_failure() {
    log "ERROR" "Installation failed!"
    echo ""
    echo -e "${RED}💀 Installation failed at phase: $1${NC}"
    echo -e "${WHITE}Recovery options:${NC}"
    echo "  1. Check the log file: ${LOG_FILE}"
    echo "  2. Re-run with --verbose for detailed output"
    echo "  3. Try minimal installation: ./install.sh --minimal"
    echo "  4. Report the issue with log file"
    echo ""
    echo -e "${WHITE}Common fixes:${NC}"
    echo "  • Ensure internet connection is stable"
    echo "  • Verify sudo privileges work"
    echo "  • Check available disk space (4GB+ recommended)"
    echo ""
    exit 1
}

# Confirmation prompt
confirm_installation() {
    if [[ "$YES_TO_ALL" == "true" ]]; then
        return 0
    fi
    
    echo -e "${WHITE}Ready to install Evil Space dotfiles?${NC}"
    echo ""
    echo "This will:"
    echo "  • Install $([ "$MINIMAL" == "true" ] && echo "~200" || echo "397") packages"
    echo "  • Configure complete desktop environment"
    echo "  • Take approximately $([ "$MINIMAL" == "true" ] && echo "20-30" || echo "45-60") minutes"
    echo ""
    
    read -p "Proceed with installation? [y/N]: " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log "INFO" "Installation cancelled by user"
        exit 0
    fi
}

# Main execution
main() {
    show_banner
    show_options
    check_requirements
    confirm_installation
    
    if run_installation; then
        show_summary
    else
        handle_failure "Installation phases"
    fi
}

# Trap errors
trap 'handle_failure "Unexpected error"' ERR

# Parse arguments and run
parse_args "$@"
main 