#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Setting up optimized theming system"
_log INFO "New architecture: static configs + dynamic color imports"
run mkdir -p "$HOME/.local/share/wallpapers"
# Link bundled wallpapers if present
if [[ -d "${DOTFILES_DIR}/assets/wallpapers" ]]; then
  run mkdir -p "$HOME/.local/share/wallpapers"
  symlink_safe "${DOTFILES_DIR}/assets/wallpapers" "$HOME/.local/share/wallpapers/dotfiles"
fi

# Create restart helper for optimized theming system
run mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/restart-theme" <<'EOF'
#!/usr/bin/env bash
# Theme restart helper for optimized dotfiles architecture
# Static configs preserved, only color files updated

# Kill running themed applications
pkill waybar 2>/dev/null || true
pkill quickshell 2>/dev/null || true
pkill dunst 2>/dev/null || true
sleep 0.5

# Restart applications to pick up new color imports
(waybar >/dev/null 2>&1 &)
if [[ -f "$HOME/.config/waybar/config-bottom" ]]; then
  waybar -c "$HOME/.config/waybar/config-bottom" -s "$HOME/.config/waybar/style-bottom.css" >/dev/null 2>&1 &
fi

# QuickShell (real-time theming - no restart needed)
if command -v quickshell >/dev/null 2>&1 && [[ -f "$HOME/.config/quickshell/Bar.qml" ]]; then
  if ! pgrep -x quickshell > /dev/null; then
    (quickshell >/dev/null 2>&1 &)
  fi
  # Note: QuickShell updates colors in real-time via ThemeColors.qml import
fi

(dunst >/dev/null 2>&1 &)
command -v hyprctl >/dev/null 2>&1 && hyprctl reload 2>/dev/null || true
command -v notify-send >/dev/null 2>&1 && notify-send "Theme Updated" "Colors refreshed, static configs preserved" || true
EOF
run chmod +x "$HOME/.local/bin/restart-theme"

_log SUCCESS "Theming configured"
