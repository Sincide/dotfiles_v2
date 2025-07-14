#!/bin/bash

# #############################################################################
# Shared Utilities for Modular Media Setup System
# This file contains all shared functions used across all scripts
# #############################################################################

# Source the configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

# === LOGGING FUNCTIONS ===
log() {
    local level="$1"
    local component="$2"
    local message="$3"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local color=""
    
    case "$level" in
        INFO)  color="$C_BLUE" ;;
        SUCCESS) color="$C_GREEN" ;;
        WARN)  color="$C_YELLOW" ;;
        ERROR) color="$C_RED" ;;
        DEBUG) color="$C_MAGENTA" ;;
    esac
    
    echo -e "${color}[$timestamp] [$level] [$component]${C_RESET} $message"
    echo "[$timestamp] [$level] [$component] $message" >> "$LOG_DIR/media-setup.log"
}

info() { log "INFO" "${SCRIPT_COMPONENT:-SYSTEM}" "$1"; }
success() { log "SUCCESS" "${SCRIPT_COMPONENT:-SYSTEM}" "$1"; }
warn() { log "WARN" "${SCRIPT_COMPONENT:-SYSTEM}" "$1"; }
error() { log "ERROR" "${SCRIPT_COMPONENT:-SYSTEM}" "$1"; }
debug() { log "DEBUG" "${SCRIPT_COMPONENT:-SYSTEM}" "$1"; }

# === STATE MANAGEMENT ===
get_state() {
    local key="$1"
    jq -r "$key // empty" "$STATE_FILE" 2>/dev/null || echo ""
}

set_state() {
    local key="$1"
    local value="$2"
    local temp_file=$(mktemp)
    
    jq --arg key "$key" --arg value "$value" --arg timestamp "$(date -Iseconds)" '
        setpath($key | split("."); $value) |
        .timestamp = $timestamp
    ' "$STATE_FILE" > "$temp_file" && mv "$temp_file" "$STATE_FILE"
}

get_setup_status() {
    local component="$1"
    get_state ".setup_status.$component"
}

set_setup_status() {
    local component="$1"
    local status="$2"
    set_state ".setup_status.$component" "$status"
}

# === VALIDATION FUNCTIONS ===
check_root() {
    if [[ $EUID -eq 0 ]]; then
        error "This script should not be run as root. It will ask for sudo when needed."
        exit 1
    fi
}

check_prerequisites() {
    local component="$1"
    local prereqs_status=$(get_setup_status "prerequisites")
    
    if [[ "$prereqs_status" != "completed" && "$component" != "prerequisites" ]]; then
        error "Prerequisites not completed. Please run 01-prerequisites/setup.sh first."
        exit 1
    fi
}

check_dependencies() {
    local component="$1"
    local -a deps=("${@:2}")
    
    for dep in "${deps[@]}"; do
        local dep_status=$(get_setup_status "$dep")
        if [[ "$dep_status" != "completed" ]]; then
            error "$component requires $dep to be completed first."
            exit 1
        fi
    done
}

# === SYSTEM FUNCTIONS ===
check_command() {
    local cmd="$1"
    if ! command -v "$cmd" &> /dev/null; then
        return 1
    fi
    return 0
}

check_package() {
    local package="$1"
    if pacman -Q "$package" &> /dev/null; then
        return 0
    fi
    return 1
}

install_packages() {
    local -a packages=("$@")
    local -a missing_packages=()
    
    for package in "${packages[@]}"; do
        if ! check_package "$package"; then
            missing_packages+=("$package")
        fi
    done
    
    if [[ ${#missing_packages[@]} -gt 0 ]]; then
        info "Installing missing packages: ${missing_packages[*]}"
        if ! yay -S --noconfirm "${missing_packages[@]}"; then
            error "Failed to install packages: ${missing_packages[*]}"
            return 1
        fi
        success "Packages installed successfully"
    else
        info "All required packages are already installed"
    fi
    
    return 0
}

# === SERVICE MANAGEMENT ===
get_service_info() {
    local service="$1"
    echo "${SERVICES[$service]}"
}

get_service_port() {
    local service="$1"
    local info=$(get_service_info "$service")
    echo "${info%%:*}"
}

get_service_config() {
    local service="$1"
    local info=$(get_service_info "$service")
    local temp="${info#*:}"
    echo "${temp%:*}"
}

get_service_user() {
    local service="$1"
    local info=$(get_service_info "$service")
    echo "${info##*:}"
}

find_available_port() {
    local start_port="$1"
    local port="$start_port"
    
    while ss -tlpn | grep -q ":$port "; do
        ((port++))
    done
    
    echo "$port"
}

enable_service() {
    local service="$1"
    
    info "Enabling and starting $service service..."
    
    if systemctl list-unit-files | grep -q "^$service.service"; then
        sudo systemctl enable "$service.service"
        sudo systemctl start "$service.service"
        
        if systemctl is-active --quiet "$service.service"; then
            success "$service service is running"
            set_state ".services.$service" "running"
            return 0
        else
            error "$service service failed to start"
            return 1
        fi
    else
        warn "$service.service not found, checking user service..."
        
        if systemctl --user list-unit-files | grep -q "^$service.service"; then
            systemctl --user enable "$service.service"
            systemctl --user start "$service.service"
            
            if systemctl --user is-active --quiet "$service.service"; then
                success "$service user service is running"
                set_state ".services.$service" "running"
                return 0
            else
                error "$service user service failed to start"
                return 1
            fi
        else
            error "No $service service found (system or user)"
            return 1
        fi
    fi
}

# === PATH MANAGEMENT ===
create_media_paths() {
    info "Creating media directory structure..."
    
    mkdir -p "$MEDIA_ROOT" "$DOWNLOADS_COMPLETE" "$DOWNLOADS_INCOMPLETE" \
             "$TV_SHOWS_PATH" "$MOVIES_PATH" "$CONFIG_BACKUP_DIR"
    
    chown -R "$MEDIA_USER:$MEDIA_GROUP" "$DOWNLOADS_ROOT" 2>/dev/null || true
    chmod -R 775 "$DOWNLOADS_ROOT" 2>/dev/null || true
    
    success "Media paths created"
    set_state ".paths.media_root" "$MEDIA_ROOT"
    set_state ".paths.downloads_complete" "$DOWNLOADS_COMPLETE"
    set_state ".paths.downloads_incomplete" "$DOWNLOADS_INCOMPLETE"
}

# === ERROR HANDLING ===
add_issue() {
    local component="$1"
    local issue="$2"
    local solution="$3"
    local timestamp=$(date -Iseconds)
    
    local temp_file=$(mktemp)
    jq --arg component "$component" --arg issue "$issue" --arg solution "$solution" --arg timestamp "$timestamp" '
        .issues += [{
            "component": $component,
            "issue": $issue,
            "solution": $solution,
            "timestamp": $timestamp
        }]
    ' "$STATE_FILE" > "$temp_file" && mv "$temp_file" "$STATE_FILE"
    
    error "ISSUE: $issue"
    warn "SOLUTION: $solution"
}

show_issues() {
    local issues=$(jq -r '.issues[] | "\(.component): \(.issue) -> \(.solution)"' "$STATE_FILE" 2>/dev/null)
    
    if [[ -n "$issues" ]]; then
        warn "Outstanding issues:"
        echo "$issues"
    fi
}

# === CONFIRMATION ===
confirm() {
    local message="$1"
    read -p "$message (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        info "Operation cancelled by user"
        exit 0
    fi
}

# === CLEANUP ===
cleanup_temp_files() {
    find /tmp -name "media-setup-*" -type f -mtime +1 -delete 2>/dev/null || true
}

# === SCRIPT HELPERS ===
show_header() {
    local component="$1"
    local description="$2"
    
    echo
    echo -e "${C_CYAN}################################################################################${C_RESET}"
    echo -e "${C_CYAN}# $component Setup: $description ${C_RESET}"
    echo -e "${C_CYAN}################################################################################${C_RESET}"
    echo
}

show_summary() {
    local component="$1"
    
    echo
    echo -e "${C_GREEN}################################################################################${C_RESET}"
    echo -e "${C_GREEN}# $component Setup Complete! ${C_RESET}"
    echo -e "${C_GREEN}################################################################################${C_RESET}"
    
    local service_info=$(get_service_info "${component,,}")
    if [[ -n "$service_info" ]]; then
        local port=$(get_service_port "${component,,}")
        echo -e "${C_GREEN}# Access URL: http://localhost:$port ${C_RESET}"
    fi
    
    echo -e "${C_GREEN}# Next: Run the next setup script or check the master setup script ${C_RESET}"
    echo -e "${C_GREEN}################################################################################${C_RESET}"
    echo
}

# Initialize on load
export SCRIPT_COMPONENT="${SCRIPT_COMPONENT:-UNKNOWN}"