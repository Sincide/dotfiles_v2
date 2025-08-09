#!/usr/bin/env bash

# Logging Utilities
#
# This script provides a set of functions for logging messages to the console
# and to a log file.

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
log() {
    local level="$1"
    local msg="$2"
    local timestamp
    timestamp=$(date '+%H:%M:%S')

    # Default to INFO if not provided
    if [[ -z "$level" ]]; then
        level="INFO"
    fi

    # Log to console
    case "$level" in
        "INFO")
            echo -e "${CYAN}[${timestamp}] INFO${NC} $msg"
            ;;
        "SUCCESS")
            echo -e "${GREEN}[${timestamp}] ✅ SUCCESS${NC} $msg"
            ;;
        "WARNING")
            echo -e "${YELLOW}[${timestamp}] ⚠️  WARNING${NC} $msg"
            ;;
        "ERROR")
            echo -e "${RED}[${timestamp}] ❌ ERROR${NC} $msg"
            ;;
        "SECTION")
            echo -e "\n${PURPLE}[${timestamp}] 🚀 === $msg ===${NC}"
            ;;
        "STEP")
            echo -e "${BLUE}[${timestamp}] 🔧 $msg${NC}"
            ;;
    esac

    # Log to file if LOG_FILE is set
    if [[ -n "${LOG_FILE:-}" ]]; then
        echo "[${timestamp}] [${level}] ${msg}" >> "$LOG_FILE"
    fi
}
