#!/usr/bin/env bash
# Unified installer entrypoint (wrapper)
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "$SCRIPT_DIR/scripts/install-v3/00-main.sh" "$@"

