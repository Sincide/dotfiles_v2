#!/usr/bin/env bash
# Shared library for installer v3 (robust logging, prompts, checks)
set -Euo pipefail

# Colors
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; PURPLE='\033[0;35m'; CYAN='\033[0;36m'; WHITE='\033[1;37m'; NC='\033[0m'

# Globals expected by callers:
# DOTFILES_DIR, LOG_DIR, MASTER_LOG, AUTO_YES, DRY_RUN, VERBOSE
# Provide safe defaults without reassigning read-only variables.
if [[ -z ${AUTO_YES+x} ]];   then AUTO_YES=false; fi
if [[ -z ${DRY_RUN+x} ]];    then DRY_RUN=false;  fi
if [[ -z ${VERBOSE+x} ]];    then VERBOSE=false;  fi

# Set LOG_DIR only if truly unset. Respect read-only vars defined by callers.
if [[ -z ${LOG_DIR+x} ]]; then
  if [[ -n ${DOTFILES_DIR+x} && -n "${DOTFILES_DIR}" ]]; then
    LOG_DIR="${DOTFILES_DIR}/logs"
  else
    LOG_DIR="${HOME}/dotfiles-install-logs"
  fi
fi

# Ensure MASTER_LOG is defined if unset.
if [[ -z ${MASTER_LOG+x} ]]; then
  MASTER_LOG="${LOG_DIR}/install_v3_current.log"
fi

mkdir -p "${LOG_DIR}"

_log() {
  local level="$1"; shift; local msg="$*"; local t; t=$(date '+%H:%M:%S')
  case "$level" in
    INFO)    echo -e "${CYAN}[${t}] INFO${NC} $msg" | tee -a "$MASTER_LOG";;
    SUCCESS) echo -e "${GREEN}[${t}] ✅ SUCCESS${NC} $msg" | tee -a "$MASTER_LOG";;
    WARN)    echo -e "${YELLOW}[${t}] ⚠️  WARNING${NC} $msg" | tee -a "$MASTER_LOG";;
    ERROR)   echo -e "${RED}[${t}] ❌ ERROR${NC} $msg" | tee -a "$MASTER_LOG";;
    SECTION) echo -e "\n${PURPLE}[${t}] 🚀 === $msg ===${NC}" | tee -a "$MASTER_LOG";;
    STEP)    echo -e "${BLUE}[${t}] 🔧 $msg${NC}" | tee -a "$MASTER_LOG";;
  esac
}

confirm() { $AUTO_YES && return 0; read -p "$1 [y/N]: " -r a; echo; [[ "$a" =~ ^[Yy]$ ]]; }

require_not_root() { if [[ $EUID -eq 0 ]]; then _log ERROR "Run as regular user, not root"; exit 1; fi; }

check_arch() { if [[ ! -f /etc/arch-release ]]; then _log WARN "Not Arch Linux"; fi; }

ensure_sudo() {
  # In dry-run mode, never prompt for sudo
  if $DRY_RUN; then return 0; fi
  if ! sudo -n true 2>/dev/null; then _log INFO "Requesting sudo"; sudo -v; fi
}

check_net() { _log STEP "Checking internet"; ping -c1 archlinux.org &>/dev/null || { _log ERROR "No internet"; exit 1; }; _log SUCCESS "Internet OK"; }

check_disk_kb() {
  local kb need_kb; kb=$(df / | awk 'NR==2{print $4}'); need_kb=$1
  if (( kb < need_kb )); then _log WARN "Low disk: $((kb/1024/1024))GB available"; confirm "Continue?" || exit 0; else _log SUCCESS "Disk OK: $((kb/1024/1024))GB"; fi
}

run() {
  # run CMD... and stream to log; respect DRY_RUN
  if $DRY_RUN; then _log INFO "[DRY] $*"; return 0; fi
  if $VERBOSE; then "$@" 2>&1 | tee -a "$MASTER_LOG"; else "$@" >>"$MASTER_LOG" 2>&1; fi
}

pac_update() {
  if command -v yay >/dev/null 2>&1; then
    run yay -Sy --noconfirm
  else
    run sudo pacman -Sy --noconfirm
  fi
}

install_pkgs() {
  # Install packages using yay when available (works for repo + AUR). Fallback to pacman.
  (($#==0)) && return 0
  local pkgs=("$@");
  if command -v yay >/dev/null 2>&1; then
    _log STEP "Installing (${#pkgs[@]}) via yay: ${pkgs[*]}"
    run yay -S --needed --noconfirm --removemake --cleanafter --sudoloop --overwrite '*' "${pkgs[@]}"
  else
    _log STEP "Installing (${#pkgs[@]}) via pacman: ${pkgs[*]}"
    run sudo pacman -S --needed --noconfirm "${pkgs[@]}"
  fi
}

yay_install() {
  # install via yay if present, otherwise attempt to bootstrap yay-bin safely
  local pkgs=("$@"); (($#==0)) && return 0
  if ! command -v yay >/dev/null 2>&1; then
    _log STEP "Bootstrapping yay-bin"
    if ! $DRY_RUN; then
      run sudo pacman -S --needed --noconfirm base-devel git
      local tmp; tmp=$(mktemp -d); pushd "$tmp" >/dev/null
      run git clone https://aur.archlinux.org/yay-bin.git
      pushd yay-bin >/dev/null
      run makepkg -si --noconfirm
      popd >/dev/null; popd >/dev/null
      run rm -rf "$tmp"
    else
      _log INFO "[DRY] would build yay-bin"
    fi
  fi
  _log STEP "Installing (${#pkgs[@]}) via yay: ${pkgs[*]}"
  run yay -S --needed --noconfirm --removemake --cleanafter --sudoloop --overwrite '*' "${pkgs[@]}"
}

symlink_safe() {
  local src="$1" dst="$2"
  [[ -e "$dst" || -L "$dst" ]] && run rm -rf "$dst"
  run ln -s "$src" "$dst"
}
