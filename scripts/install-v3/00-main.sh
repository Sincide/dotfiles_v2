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
  "8|Snapper + Limine|modules/08_snapper_limine.sh"
  "9|AI (optional)|modules/09_ai.sh"
  "10|Virtualization (optional)|modules/10_virtualization.sh"
  "11|Storage (optional)|modules/11_storage.sh"
  "12|User Setup|modules/12_user_setup.sh"
  "13|Claude Code (optional)|modules/13_claude_code.sh"
  "14|Deploy Scripts|modules/14_deploy_scripts.sh"
  "15|Dashboard (optional)|modules/15_dashboard.sh"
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

post_install_checks() {
  _log SECTION "Post-install checks"

  # Core commands
  local core_cmds=(hyprland waybar dunst rofi alacritty fish nvim yay pipewire wireplumber hypridle hyprlock)
  local missing_cmds=()
  for c in "${core_cmds[@]}"; do
    command -v "$c" >/dev/null 2>&1 || missing_cmds+=("$c")
  done
  if ((${#missing_cmds[@]}==0)); then
    _log SUCCESS "Core commands present"
  else
    _log WARN "Missing commands: ${missing_cmds[*]}"
  fi

  # Key symlinks
  local cfgs=(hypr waybar alacritty fish dunst rofi swappy matugen gtk-3.0 gtk-4.0)
  local missing_links=()
  for n in "${cfgs[@]}"; do
    local dst
    case "$n" in
      gtk-3.0|gtk-4.0) dst="$HOME/.config/$n" ;;
      *) dst="$HOME/.config/$n" ;;
    esac
    [[ -e "$dst" || -L "$dst" ]] || missing_links+=("$n")
  done
  if ((${#missing_links[@]}==0)); then
    _log SUCCESS "Dotfile links present"
  else
    _log WARN "Missing dotfile links: ${missing_links[*]}"
  fi

  # Package repo (chaotic-aur)
  if grep -q '\[chaotic-aur\]' /etc/pacman.conf 2>/dev/null; then
    _log SUCCESS "Chaotic-AUR configured"
  else
    _log WARN "Chaotic-AUR repo not configured"
  fi

  # Services (best-effort)
  systemctl is-enabled --quiet NetworkManager 2>/dev/null && \
    _log SUCCESS "NetworkManager enabled" || _log WARN "NetworkManager not enabled"
  if command -v bluetoothctl >/dev/null 2>&1; then
    systemctl is-enabled --quiet bluetooth 2>/dev/null && \
      _log SUCCESS "Bluetooth enabled" || _log WARN "Bluetooth not enabled"
  fi

  if command -v ollama >/dev/null 2>&1; then
    systemctl --user is-enabled ollama.service >/dev/null 2>&1 && \
      _log SUCCESS "Ollama user service enabled" || _log WARN "Ollama user service not enabled"
  fi

  # Prepare optional screensaver runtime validation script
  _log STEP "Preparing screensaver validation helper"
  mkdir -p "$HOME/.local/bin"
  cat > "$HOME/.local/bin/validate-screensaver" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
log() { echo "[validate] $*"; }

# Only validate in a Hyprland Wayland session
if [[ "${XDG_SESSION_TYPE:-}" != "wayland" ]] || ! command -v hyprctl >/dev/null 2>&1; then
  echo "Not in a Hyprland Wayland session; skipping runtime validation."
  exit 0
fi

# Ensure hypridle is running so on-resume triggers
if ! pgrep -x hypridle >/dev/null 2>&1; then
  log "Starting hypridle"
  hypridle & disown
  sleep 0.5
fi

# Clean any previous screensaver sessions
pkill -f "alacritty --class Screensaver" 2>/dev/null || true
sleep 0.2

# Launch the screensaver
log "Launching screensaver"
if ! command -v nihilix-launch-screensaver >/dev/null 2>&1; then
  if [[ -x "$HOME/.local/bin/nihilix-launch-screensaver" ]]; then
    "$HOME/.local/bin/nihilix-launch-screensaver" force || true
  else
    echo "nihilix-launch-screensaver not found"; exit 1
  fi
else
  nihilix-launch-screensaver force || true
fi

# Wait for it to appear
for _ in {1..30}; do
  pgrep -f "alacritty --class Screensaver" >/dev/null && break
  sleep 0.1
done
if ! pgrep -f "alacritty --class Screensaver" >/dev/null; then
  echo "Failed to launch screensaver"; exit 1
fi
echo "Screensaver launched. Move mouse within 10 seconds to dismiss..."

# Wait for dismissal via on-resume
for _ in {1..100}; do
  if ! pgrep -f "alacritty --class Screensaver" >/dev/null; then
    echo "Dismiss detected (on-resume). Success."; exit 0
  fi
  sleep 0.1
done
echo "Screensaver did not auto-dismiss; check hypridle on-resume."; exit 2
EOF
  chmod +x "$HOME/.local/bin/validate-screensaver" || true

  # Optionally run now if in Hyprland session
  if [[ "${XDG_SESSION_TYPE:-}" == "wayland" ]] && command -v hyprctl >/dev/null 2>&1; then
    if confirm "Run screensaver validation now?"; then
      _log STEP "Running screensaver validation"
      "$HOME/.local/bin/validate-screensaver" | tee -a "$MASTER_LOG" || true
    else
      _log INFO "You can run: validate-screensaver later from your session"
    fi
  else
    _log INFO "Not in Hyprland session; validator installed as validate-screensaver"
  fi

  _log SUCCESS "Checks complete"
}

post_install_checks

_log SECTION "Installation Complete"
_log SUCCESS "All phases finished"

# Offer reboot (skips if AUTO_YES=true in which case we reboot automatically)
if confirm "Reboot now to finalize setup?"; then
  _log INFO "Rebooting..."
  if ! $DRY_RUN; then
    systemctl reboot || sudo reboot || true
  else
    _log INFO "[DRY] systemctl reboot"
  fi
else
  _log INFO "You can reboot later to apply all changes."
fi
