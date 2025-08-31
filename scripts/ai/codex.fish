#!/usr/bin/env fish
# Idempotent installer/updater for @openai/codex using a user-local npm prefix.

function info; echo "[INFO] $argv"; end
function warn; echo "[WARN] $argv" 1>&2; end
function die;  echo "[ERR ] $argv"  1>&2; exit 1; end

set -l PKG "@openai/codex"
set -l NPM_PREFIX "$HOME/.npm-global"
set -l FISH_CFG "$HOME/.config/fish/config.fish"
set -l PATH_LINE 'set -gx PATH $HOME/.npm-global/bin $PATH'

# 1) Pre-reqs
type -q node; or die "nodejs is not installed. On Arch: sudo pacman -S nodejs npm"
type -q npm;  or die "npm is not installed.     On Arch: sudo pacman -S npm"

# 2) Ensure user-local global prefix
set -l current_prefix (npm config get prefix 2>/dev/null)
if test "$current_prefix" != "$NPM_PREFIX"
    info "Setting npm global prefix to $NPM_PREFIX"
    mkdir -p "$NPM_PREFIX"; or die "Failed creating $NPM_PREFIX"
    npm config set prefix "$NPM_PREFIX"; or die "Failed to set npm prefix"
else
    info "npm global prefix already set to $NPM_PREFIX"
end

# 3) Ensure ~/.npm-global/bin is on PATH in Fish config (idempotent)
set -l has_path 0
if test -f "$FISH_CFG"
    command grep -Fq "$PATH_LINE" "$FISH_CFG"; and set has_path 1
end

if test $has_path -eq 0
    info "Adding ~/.npm-global/bin to PATH in $FISH_CFG"
    mkdir -p (dirname "$FISH_CFG"); or die "Failed creating config dir"
    echo "" >> "$FISH_CFG"
    echo "# Added by codex installer: ensure npm global bin is first in PATH" >> "$FISH_CFG"
    echo "$PATH_LINE" >> "$FISH_CFG"
else
    info "Fish PATH already includes ~/.npm-global/bin (config file)"
end

# Also make sure current session has it
if not contains -- "$HOME/.npm-global/bin" $PATH
    set -gx PATH $HOME/.npm-global/bin $PATH
end

# 4) Determine latest vs current versions
set -l latest (npm view $PKG version 2>/dev/null)
test -n "$latest"; or die "Unable to query latest version for $PKG (network or npm issue)."

set -l current ""
if type -q codex
    set current (codex --version ^/dev/null | string trim)
end

# 5) Install or update
if test -z "$current"
    info "Installing $PKG@$latest"
    npm install -g $PKG@latest; or die "npm install failed"
else if test "$current" != "$latest"
    info "Updating $PKG from $current to $latest"
    npm install -g $PKG@latest; or die "npm update failed"
else
    info "$PKG is already up to date ($current)"
end

info "Done. Start a new Fish session or run: exec fish"
info "Then use: codex  # Codex CLI is now on your PATH"

