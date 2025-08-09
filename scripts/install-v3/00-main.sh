#!/usr/bin/env bash
# New installer v3 main entrypoint
set -Euo pipefail

readonly DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
readonly LOG_DIR="${DOTFILES_DIR}/logs"
readonly MASTER_LOG="${LOG_DIR}/install_v3_$(date +%Y%m%d_%H%M%S).log"
readonly STATE_FILE="${LOG_DIR}/install_v3.state"
AUTO_YES=false; DRY_RUN=false; VERBOSE=false; MINIMAL=false; RESUME=false

print_help() {
cat <<EOF
Evil Space Installer v3 (rewritten modules)
Usage: $0 [opts]
  -y --yes       Auto-confirm
  -n --dry-run   No changes
  -v --verbose   Stream output
  -m --minimal   Minimal feature set
  -r --resume    Resume last failed phase
  -h --help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -y|--yes) AUTO_YES=true; shift;;
    -n|--dry-run) DRY_RUN=true; shift;;
    -v|--verbose) VERBOSE=true; shift;;
    -m|--minimal) MINIMAL=true; shift;;
    -r|--resume) RESUME=true; shift;;
    -h|--help) print_help; exit 0;;
    *) echo "Unknown option: $1"; print_help; exit 1;;
  esac
done

# Export flags so they are visible to module subprocesses
export DOTFILES_DIR LOG_DIR MASTER_LOG AUTO_YES DRY_RUN VERBOSE MINIMAL RESUME

source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

require_not_root
check_arch
ensure_sudo
check_net
check_disk_kb $((4*1024*1024))

# Phases map to new rewritten modules under scripts/install-v3/modules/
PHASES=(
  "1|Prerequisites|modules/01_prerequisites.sh"
  "2|Chaotic AUR|modules/02_chaotic_aur.sh"
  "3|Packages|modules/03_packages.sh"
  "4|Deploy Dotfiles|modules/04_deploy_dotfiles.sh"
  "5|Theming|modules/05_theming.sh"
  "6|User Groups|modules/06_user_groups.sh"
  "7|Services|modules/07_services.sh"
  "8|AI (optional)|modules/08_ai.sh"
  "9|Virtualization (optional)|modules/09_virtualization.sh"
  "10|Storage (optional)|modules/10_storage.sh"
  "11|User Setup|modules/11_user_setup.sh"
  "12|Claude Code (optional)|modules/12_claude_code.sh"
  "13|Deploy Scripts|modules/13_deploy_scripts.sh"
  "14|Dashboard (optional)|modules/14_dashboard.sh"
)

save_state(){ echo "$1" > "$STATE_FILE"; }
load_state(){ [[ -f "$STATE_FILE" ]] && cat "$STATE_FILE" || echo ""; }

_log SECTION "Starting Installer v3"
_log INFO "Log: $MASTER_LOG"

start_from=1; if $RESUME; then last=$(load_state); [[ -n "$last" ]] && start_from=$((last+1)); fi

for ent in "${PHASES[@]}"; do
  IFS='|' read -r idx name path <<<"$ent"
  (( idx < start_from )) && continue
  _log SECTION "Phase ${idx}: ${name}"
  if ! bash "${DOTFILES_DIR}/scripts/install-v3/${path}"; then
    _log ERROR "Phase failed: ${name}"; _log INFO "Fix and run with --resume"; exit 1
  fi
  save_state "$idx"
  _log SUCCESS "Completed: ${name}"

done

_log SECTION "Installation Complete"
_log SUCCESS "All phases finished"
