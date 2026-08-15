#!/usr/bin/env bash
set -euo pipefail

CYBERCP_ROOT="${CYBERCP_ROOT:-/usr/local/CyberCP}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

[[ -x "$CYBERCP_ROOT/bin/python" ]] || { echo "CyberPanel Python not found." >&2; exit 1; }
[[ -x /usr/bin/wp && -x /usr/local/bin/wp ]] || {
  echo "FAIL: executable WP-CLI is required at /usr/bin/wp and /usr/local/bin/wp" >&2
  exit 1
}

CYBERCP_ROOT="$CYBERCP_ROOT" "$CYBERCP_ROOT/bin/python" "$SCRIPT_DIR/tests/verify_cyberpanel.py"

echo "Verification passed."
