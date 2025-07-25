#!/bin/bash

# Shared Utility Functions for Fedora Setup Scripts
# Centralized common functionality to reduce code duplication

# Ensure script exits on error, unset variables, and pipe failures
set -euo pipefail

# Define global read-only variables
readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")"/../.. && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly FEDORA_SETUP_DIR="${DOTFILES_DIR}/scripts/fedora-setup"

# Colors for terminal output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[0;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m' # No Color

# Default CLI flags (can be overridden by scripts)
DRY_RUN=${DRY_RUN:-false}
SKIP_CONFIRMATION=${SKIP_CONFIRMATION:-false}
DEBUG=${DEBUG:-false}

# --- Common Initialization ---

# Standard script initialization with automatic LOG_FILE generation
# Arguments: $1 = Script name (optional, auto-detected if not provided)
init_script() {
    local script_name="${1:-$(basename "${BASH_SOURCE[1]}")}"
    local log_base="${script_name%.sh}"
    
    # Auto-generate LOG_FILE if not set
    if [[ -z "${LOG_FILE:-}" ]]; then
        LOG_FILE="${LOG_DIR}/${log_base}_$(date +%Y%m%d_%H%M%S).log"
    fi
    
    mkdir -p "$LOG_DIR"
    echo "Starting $script_name - $(date)" >> "$LOG_FILE"
    echo "[LOG] Script: $script_name" >> "$LOG_FILE"
    
    # Export for use by other functions
    export LOG_FILE
}

# Legacy function for backward compatibility
init_logging() {
    init_script "$@"
}

# --- Logging Functions ---

# Log an informational message
log_info() { 
    local msg="[INFO] $1"
    echo -e "${BLUE}$msg${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "${LOG_FILE:-/dev/null}"
}

# Log a success message
log_success() { 
    local msg="[SUCCESS] $1"
    echo -e "${GREEN}✓ $msg${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "${LOG_FILE:-/dev/null}"
}

# Log an error message and print to stderr
log_error() { 
    local msg="[ERROR] $1"
    echo -e "${RED}✗ $msg${NC}" >&2
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "${LOG_FILE:-/dev/null}"
}

# Log a warning message
log_warning() { 
    local msg="[WARNING] $1"
    echo -e "${YELLOW}⚠ $msg${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') $msg" >> "${LOG_FILE:-/dev/null}"
}

# Log a section header
log_section() { 
    local msg="$1"
    echo -e "${CYAN}=== $msg ===${NC}"
    echo "$(date +'%Y-%m-%d %H:%M:%S') [SECTION] $msg" >> "${LOG_FILE:-/dev/null}"
}

# --- Common Checks ---

# Check if the script is running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        log_error "This script should not be run as root. Please run as a regular user with sudo privileges."
        exit 1
    fi
}

# Check if the operating system is Fedora
check_fedora() {
    log_info "Checking if running on Fedora Linux..."
    if [[ ! -f /etc/fedora-release ]]; then
        log_error "This script is designed for Fedora Linux. Detected OS: $(cat /etc/os-release | grep PRETTY_NAME | cut -d'"' -f2)"
        exit 1
    fi
    local fedora_version=$(rpm -E %fedora)
    log_success "Detected Fedora $fedora_version"
    if [[ $fedora_version -lt 39 ]]; then
        log_warning "Fedora version $fedora_version is quite old. This setup is tested on Fedora 39+ - you may encounter issues."
    elif [[ $fedora_version -ge 42 ]]; then
        log_warning "Fedora version $fedora_version is very new. Some packages may not be available yet."
    else
        log_success "Fedora version $fedora_version is supported."
    fi
}

# --- Common Argument Parsing ---

# Standard argument parsing for all scripts
# Sets global variables: DRY_RUN, SKIP_CONFIRMATION, DEBUG, etc.
parse_common_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --dry-run)
                DRY_RUN=true
                log_info "Running in dry-run mode"
                shift
                ;;
            --yes)
                SKIP_CONFIRMATION=true
                log_info "Skipping confirmations"
                shift
                ;;
            --debug)
                DEBUG=true
                set -x  # Enable bash debug mode
                log_info "Debug mode enabled"
                shift
                ;;
            --help|-h)
                if declare -f show_help >/dev/null; then
                    show_help
                else
                    echo "Help function not defined in this script"
                fi
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                if declare -f show_help >/dev/null; then
                    show_help
                fi
                exit 1
                ;;
        esac
    done
}

# --- Package Management Functions ---

# Check if a DNF repository exists (with multiple naming patterns)
# Arguments: $1 = Repository name (e.g., "rpmfusion-free-release", "solopasha:hyprland")
repo_exists() {
    local repo_name="$1"
    # Check exact match first in /etc/yum.repos.d/
    if [[ -f "/etc/yum.repos.d/${repo_name}.repo" ]]; then return 0; fi
    # For RPM Fusion, check multiple patterns
    case "$repo_name" in
        "rpmfusion-free-release")
            if ls /etc/yum.repos.d/*rpmfusion*free* 2>/dev/null | head -1 >/dev/null; then return 0; fi
            if dnf repolist --enabled 2>/dev/null | grep -q "rpmfusion.*free"; then return 0; fi
            ;;
        "rpmfusion-nonfree-release")
            if ls /etc/yum.repos.d/*rpmfusion*nonfree* 2>/dev/null | head -1 >/dev/null; then return 0; fi
            if dnf repolist --enabled 2>/dev/null | grep -q "rpmfusion.*nonfree"; then return 0; fi
            ;;
        *) # For COPRs, check common patterns
            local patterns=(
                "_copr:copr.fedorainfracloud.org:${repo_name}"
                "copr:copr.fedorainfracloud.org:${repo_name}"
                "_copr_${repo_name//\//_}"
                "copr_${repo_name//\//_}"
            )
            for pattern in "${patterns[@]}"; do
                if [[ -f "/etc/yum.repos.d/${pattern}.repo" ]]; then return 0; fi
            done
            if ls /etc/yum.repos.d/*copr* 2>/dev/null | xargs grep -l "$repo_name" &>/dev/null; then return 0; fi
            if dnf repolist --enabled 2>/dev/null | grep -q "$repo_name"; then return 0; fi
            ;;
    esac
    return 1
}

# Robust package installation function
# Arguments: $1 = Category name (e.g., "Essential", "Development")
#            $@ = List of packages to install
install_packages() {
    local category="$1"
    shift
    local packages_to_install=("$@")
    
    if [[ ${#packages_to_install[@]} -eq 0 ]]; then
        log_warning "No packages to install for $category."
        return 0
    fi
    
    log_section "Installing $category Packages (${#packages_to_install[@]} packages)"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would install the following packages:"
        printf '  • %s\n' "${packages_to_install[@]}"
        return 0
    fi
    
    local failed_packages=()
    local installed_count=0
    local total_count=${#packages_to_install[@]}

    for package in "${packages_to_install[@]}"; do
        [[ -z "$package" ]] && continue
        
        log_info "[${installed_count}/${total_count}] Installing: $package"
        
        if dnf list installed "$package" &>/dev/null; then
            log_success "$package is already installed."
            installed_count=$((installed_count + 1))
            continue
        fi
        
        # Attempt to install the package
        set +e # Temporarily disable exit on error to capture dnf's output
        sudo dnf install -y "$package" >> "${LOG_FILE:-/dev/null}" 2>&1
        local dnf_exit_code=$?
        set -e # Re-enable exit on error

        if [[ $dnf_exit_code -eq 0 ]]; then
            # Verify the installation explicitly
            if dnf list installed "$package" &>/dev/null; then
                log_success "Successfully installed and verified $package."
                installed_count=$((installed_count + 1))
            else
                log_error "Installation of $package failed (verification failed). See log for details)."
                failed_packages+=("$package")
            fi
        else
            log_error "Installation of $package failed (dnf exit code: $dnf_exit_code). See log for details."
            failed_packages+=("$package")
        fi
    done
    
    log_info "$category installation summary: $installed_count/$total_count packages installed."
    
    if [[ ${#failed_packages[@]} -gt 0 ]]; then
        log_warning "The following packages in $category failed to install:"
        printf '  • %s\n' "${failed_packages[@]}"
        
        # Only return error if more than 50% of packages failed (critical failure)
        local failure_rate=$((${#failed_packages[@]} * 100 / $total_count))
        if [[ $failure_rate -gt 50 ]]; then
            log_error "Critical failure: $failure_rate% of packages failed to install"
            return 1
        else
            log_warning "Non-critical failure: $failure_rate% of packages failed (continuing)"
        fi
    fi
    
    return 0
}

# Robust Flatpak installation function
# Arguments: $1 = Category name (e.g., "Flatpak Apps")
#            $@ = List of Flatpak application IDs to install
install_flatpaks() {
    local category="$1"
    shift
    local flatpaks_to_install=("$@")
    
    if [[ ${#flatpaks_to_install[@]} -eq 0 ]]; then
        log_warning "No Flatpak applications to install for $category."
        return 0
    fi
    
    log_section "Installing $category (${#flatpaks_to_install[@]} apps)"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would install the following Flatpak applications:"
        printf '  • %s\n' "${flatpaks_to_install[@]}"
        return 0
    fi
    
    local failed_apps=()
    local installed_count=0
    local total_count=${#flatpaks_to_install[@]}

    for app in "${flatpaks_to_install[@]}"; do
        log_info "[${installed_count}/${total_count}] Installing: $app"
        
        if flatpak list --app --columns=application | grep -q "^$app$"; then
            log_success "$app is already installed."
            installed_count=$((installed_count + 1))
            continue
        fi

        set +e # Temporarily disable exit on error
        # Prefer user installation, fallback to system
        flatpak install --user -y flathub "$app" >> "${LOG_FILE:-/dev/null}" 2>&1
        local flatpak_exit_code=$?

        if [[ $flatpak_exit_code -ne 0 ]]; then
            log_warning "User installation failed, trying system-wide installation..."
            sudo flatpak install --system -y flathub "$app" >> "${LOG_FILE:-/dev/null}" 2>&1
            flatpak_exit_code=$?
        fi
        set -e # Re-enable exit on error

        if [[ $flatpak_exit_code -eq 0 ]]; then
            if flatpak list --app --columns=application | grep -q "^$app$"; then
                log_success "Successfully installed and verified $app."
                installed_count=$((installed_count + 1))
            else
                log_error "Installation of $app failed (verification failed). See log for details."
                failed_apps+=("$app")
            fi
        else
            log_error "Installation of $app failed (flatpak exit code: $flatpak_exit_code). See log for details."
            failed_apps+=("$app")
        fi
    done

    log_info "Flatpak installation summary: $installed_count/$total_count applications installed."

    if [[ ${#failed_apps[@]} -gt 0 ]]; then
        log_error "The following Flatpak applications failed to install:"
        printf '  • %s\n' "${failed_apps[@]}"
        return 1
    fi
    
    return 0
}

# --- Service Management Functions ---

# Enable and start a systemd service
enable_service() {
    local service="$1"
    local user_service="${2:-false}"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would enable service: $service"
        return 0
    fi
    
    if [[ "$user_service" == "true" ]]; then
        if systemctl --user enable "$service" && systemctl --user start "$service"; then
            log_success "Enabled user service: $service"
        else
            log_error "Failed to enable user service: $service"
            return 1
        fi
    else
        if sudo systemctl enable "$service" && sudo systemctl start "$service"; then
            log_success "Enabled system service: $service"
        else
            log_error "Failed to enable system service: $service"
            return 1
        fi
    fi
}

# Check if a service is running
is_service_running() {
    local service="$1"
    local user_service="${2:-false}"
    
    if [[ "$user_service" == "true" ]]; then
        systemctl --user is-active --quiet "$service" 2>/dev/null
    else
        systemctl is-active --quiet "$service" 2>/dev/null
    fi
}

# --- File Management Functions ---

# Safely create symlink with backup
create_symlink() {
    local source="$1"
    local target="$2"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY RUN] Would create symlink: $target -> $source"
        return 0
    fi
    
    # Create target directory if it doesn't exist
    local target_dir="$(dirname "$target")"
    mkdir -p "$target_dir"
    
    # Backup existing file/link
    if [[ -e "$target" || -L "$target" ]]; then
        local backup="${target}.backup.$(date +%Y%m%d_%H%M%S)"
        log_info "Backing up existing file: $target -> $backup"
        mv "$target" "$backup"
    fi
    
    if ln -sf "$source" "$target"; then
        log_success "Created symlink: $target -> $source"
    else
        log_error "Failed to create symlink: $target -> $source"
        return 1
    fi
}

# --- Confirmation Functions ---

# Ask for user confirmation (respects SKIP_CONFIRMATION)
confirm() {
    local message="$1"
    local default="${2:-n}"  # Default to 'n' if not specified
    
    if [[ "$SKIP_CONFIRMATION" == "true" ]]; then
        log_info "Auto-confirming: $message"
        return 0
    fi
    
    echo -n "$message "
    read -p "[y/N]: " -n 1 -r
    echo
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        return 0
    else
        return 1
    fi
}

# --- Error Handling ---

# Trap function for cleanup on exit
cleanup_on_exit() {
    local exit_code=$?
    if [[ $exit_code -ne 0 ]]; then
        log_error "Script exited with error code: $exit_code"
        log_info "Check log file for details: ${LOG_FILE:-'No log file set'}"
    fi
}

# Set up error handling for a script
setup_error_handling() {
    trap cleanup_on_exit EXIT
    set -euo pipefail
}