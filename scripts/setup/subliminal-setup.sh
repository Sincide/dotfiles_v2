#!/bin/bash

# Setup script for subliminal configuration
# This script creates the necessary symlinks for subliminal config

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(dirname "$(dirname "$SCRIPT_DIR")")"
CONFIG_SOURCE="$DOTFILES_DIR/config/subliminal/subliminal.toml"
CONFIG_TARGET="$HOME/.config/subliminal/subliminal.toml"

echo "🔧 Setting up subliminal configuration..."

# Create config directory if it doesn't exist
mkdir -p "$HOME/.config/subliminal"

# Create symlink
if [ -L "$CONFIG_TARGET" ]; then
    echo "📎 Removing existing symlink..."
    rm "$CONFIG_TARGET"
elif [ -f "$CONFIG_TARGET" ]; then
    echo "💾 Backing up existing config..."
    mv "$CONFIG_TARGET" "$CONFIG_TARGET.backup"
fi

echo "🔗 Creating symlink: $CONFIG_TARGET -> $CONFIG_SOURCE"
ln -sf "$CONFIG_SOURCE" "$CONFIG_TARGET"

echo "✅ Subliminal configuration setup complete!"
echo "📝 You can now edit the config at: $CONFIG_SOURCE"
echo "💡 To enable API keys for better detection, edit the config and set:"
echo "   - tmdb = true (requires TMDB API key)"
echo "   - tvdb = true (requires TVDB API key)"
echo "   - omdb = true (requires OMDb API key)" 