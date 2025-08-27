#!/usr/bin/env bash
set -Euo pipefail
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOG_DIR="${DOTFILES_DIR}/logs"; MASTER_LOG="${MASTER_LOG:-$LOG_DIR/install_v3_current.log}"
source "${DOTFILES_DIR}/scripts/install-v3/lib.sh"

_log STEP "Enabling essential user/system services"
ensure_sudo

# System services
run sudo systemctl enable --now NetworkManager || true

# Docker service (if installed)
if command -v docker >/dev/null 2>&1; then
    _log STEP "Enabling Docker service"
    run sudo systemctl enable --now docker || true
    _log SUCCESS "Docker service enabled"
else
    _log INFO "Docker not installed, skipping service enablement"
fi

# User services
run systemctl --user enable --now pipewire-pulse || true
run systemctl --user enable --now wireplumber || true

# CoreCtrl polkit permissions (for GPU control)
if command -v corectrl >/dev/null 2>&1; then
    _log STEP "Setting up CoreCtrl GPU control permissions"
    
    # Create polkit rule for corectrl
    local corectrl_rule="/etc/polkit-1/rules.d/90-corectrl.rules"
    if [[ ! -f "$corectrl_rule" ]]; then
        run sudo tee "$corectrl_rule" > /dev/null << 'EOF'
polkit.addRule(function(action, subject) {
    if ((action.id == "org.corectrl.helper.init" ||
         action.id == "org.corectrl.helperkiller.init") &&
        subject.local == true &&
        subject.active == true &&
        subject.isInGroup("wheel")) {
            return polkit.Result.YES;
    }
});
EOF
        
        # Restart polkit to apply new rules
        run sudo systemctl restart polkit || true
        _log SUCCESS "CoreCtrl polkit rules configured"
    else
        _log INFO "CoreCtrl polkit rules already exist"
    fi
    
    # Ensure user is in wheel group
    if ! groups | grep -q wheel; then
        run sudo usermod -a -G wheel "$USER"
        _log SUCCESS "Added $USER to wheel group for GPU control"
        _log WARN "You may need to log out and back in for group changes to take effect"
    fi
else
    _log INFO "CoreCtrl not installed, skipping GPU control setup"
fi

_log SUCCESS "Services configured"
