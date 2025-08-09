#!/usr/bin/env bash

# Evil Space Dotfiles - V2 Installation Script
#
# This script orchestrates the entire installation process for the Evil Space
# dotfiles. It is designed to be modular, robust, and user-friendly.
#
# Usage:
#   ./install.sh [OPTIONS]
#
# Options:
#   -m, --minimal     Install only essential components
#   -y, --yes         Auto-confirm all prompts
#   -d, --dry-run     Preview installation without changes
#   -v, --verbose     Show detailed output
#   -h, --help        Show this help message

set -euo pipefail

# --- Configuration ---
readonly SCRIPT_NAME="Evil Space Installer V2"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly DOTFILES_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly LOG_FILE="${LOG_DIR}/install-v2_$(date +%Y%m%d_%H%M%S).log"

# --- Flags ---
MINIMAL=false
YES_TO_ALL=false
DRY_RUN=false
VERBOSE=false

# --- Colors ---
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly PURPLE='\033[0;35m'
readonly CYAN='\033[0;36m'
readonly WHITE='\033[1;37m'
readonly NC='\033[0m' # No Color

# --- Logging ---
init_logging() {
    mkdir -p "$LOG_DIR"
    touch "$LOG_FILE"
}

log() {
    local level="$1"
    local msg="$2"
    local timestamp
    timestamp=$(date '+%H:%M:%S')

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

# --- Argument Parsing ---
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -m|--minimal)
                MINIMAL=true
                shift
                ;;
            -y|--yes)
                YES_TO_ALL=true
                shift
                ;;
            -d|--dry-run)
                DRY_RUN=true
                shift
                ;;
            -v|--verbose)
                VERBOSE=true
                shift
                ;;
            -h|--help)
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
${WHITE}${SCRIPT_NAME}${NC}

Orchestrates the installation of the Evil Space dotfiles.

${WHITE}USAGE:${NC}
    ./install.sh [OPTIONS]

${WHITE}OPTIONS:${NC}
    -m, --minimal     Install only essential components
    -y, --yes         Auto-confirm all prompts
    -d, --dry-run     Preview installation without changes
    -v, --verbose     Show detailed output
    -h, --help        Show this help message

${WHITE}EXAMPLES:${NC}
    ./install.sh              # Interactive full installation
    ./install.sh -y           # Automated full installation
    ./install.sh -m           # Minimal installation
    ./install.sh -d           # Dry run
EOF
}

# --- Installation Phases ---
run_phase() {
    local script="$1"
    local description="$2"
    local phase_num="$3"
    local total_phases="$4"

    log "SECTION" "Phase $phase_num/$total_phases: $description"

    local script_path="${SCRIPT_DIR}/${script}"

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

    local script_args=()
    [[ "$YES_TO_ALL" == "true" ]] && script_args+=("--yes")
    [[ "$MINIMAL" == "true" ]] && script_args+=("--minimal")
    [[ "$VERBOSE" == "true" ]] && script_args+=("--verbose")

    if "$script_path" "${script_args[@]}"; then
        log "SUCCESS" "Phase completed: $description"
        return 0
    else
        log "ERROR" "Phase failed: $description"
        return 1
    fi
}

# --- Main Execution ---
main() {
    init_logging
    parse_args "$@"

    log "INFO" "Starting ${SCRIPT_NAME}"
    log "INFO" "Log file: ${LOG_FILE}"

    if [[ "$DRY_RUN" == "true" ]]; then
        log "WARNING" "Running in dry-run mode. No changes will be made."
    fi

    local total_phases=7

    run_phase "01-check-requirements.sh" "System Requirements Check" 1 "${total_phases}" || exit 1
    run_phase "02-configure-pacman.sh" "Pacman Configuration" 2 "${total_phases}" || exit 1
    run_phase "03-install-packages.sh" "Package Installation" 3 "${total_phases}" || exit 1
    run_phase "04-deploy-dotfiles.sh" "Dotfiles Deployment" 4 "${total_phases}" || exit 1
    run_phase "05-configure-system.sh" "System Configuration" 5 "${total_phases}" || exit 1
    run_phase "06-setup-theming.sh" "Theming Setup" 6 "${total_phases}" || exit 1
    run_phase "07-setup-services.sh" "Service Setup" 7 "${total_phases}" || exit 1

    log "SUCCESS" "Installation completed successfully!"
    echo -e "\n${GREEN}Welcome to the Evil Space! 🚀${NC}"
    echo -e "Please reboot your system to apply all changes."
}

main "$@"
