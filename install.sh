#!/usr/bin/env bash
set -euo pipefail

CYBERCP_ROOT="${CYBERCP_ROOT:-/usr/local/CyberCP}"
BACKUP_ROOT="${BACKUP_ROOT:-/root/cyberpanel-local-patches}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_PATCH="$SCRIPT_DIR/patches/wp-toolkit-backend.patch"
FRONTEND_PATCH="$SCRIPT_DIR/patches/wp-toolkit-frontend.patch"
PYTHON_BIN="$CYBERCP_ROOT/bin/python"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this installer as root." >&2
  exit 1
fi

for required in patch timeout sudo; do
  command -v "$required" >/dev/null || { echo "Missing command: $required" >&2; exit 1; }
done

[[ -x /usr/local/bin/wp ]] || { echo "WP-CLI not found at /usr/local/bin/wp" >&2; exit 1; }
[[ -x "$PYTHON_BIN" ]] || { echo "CyberPanel Python not found: $PYTHON_BIN" >&2; exit 1; }
[[ -f "$CYBERCP_ROOT/websiteFunctions/website.py" ]] || { echo "CyberPanel source tree not found." >&2; exit 1; }

patch_state() {
  local patch_file="$1"
  if patch --dry-run --silent -p1 -d "$CYBERCP_ROOT" < "$patch_file"; then
    echo applicable
  elif patch --dry-run --silent -R -p1 -d "$CYBERCP_ROOT" < "$patch_file"; then
    echo applied
  else
    echo incompatible
  fi
}

backend_state="$(patch_state "$BACKEND_PATCH")"
frontend_state="$(patch_state "$FRONTEND_PATCH")"

if [[ "$backend_state" == incompatible || "$frontend_state" == incompatible ]]; then
  echo "Patch is incompatible with this CyberPanel version; no files changed." >&2
  echo "Backend: $backend_state; frontend: $frontend_state" >&2
  exit 2
fi

stamp="$(date -u +%Y%m%d-%H%M%S)"
backup_dir="$BACKUP_ROOT/wp-cyberpanel-$stamp"
mkdir -p "$backup_dir/original" "$backup_dir/patches"
cp -a "$CYBERCP_ROOT/websiteFunctions/website.py" "$backup_dir/original/"
cp -a "$CYBERCP_ROOT/websiteFunctions/templates/websiteFunctions/WPsitesList.html" "$backup_dir/original/"
cp -a "$BACKEND_PATCH" "$FRONTEND_PATCH" "$backup_dir/patches/"

if [[ ! -e /usr/bin/wp ]]; then
  ln -s /usr/local/bin/wp /usr/bin/wp
  touch "$backup_dir/created-wp-symlink"
elif [[ "$(readlink -f /usr/bin/wp)" != /usr/local/bin/wp ]]; then
  echo "/usr/bin/wp exists but does not resolve to /usr/local/bin/wp; aborting." >&2
  exit 3
fi

[[ "$backend_state" == applied ]] || patch --batch -p1 -d "$CYBERCP_ROOT" < "$BACKEND_PATCH"
[[ "$frontend_state" == applied ]] || patch --batch -p1 -d "$CYBERCP_ROOT" < "$FRONTEND_PATCH"

"$PYTHON_BIN" -m py_compile "$CYBERCP_ROOT/websiteFunctions/website.py"
sha256sum "$backup_dir"/original/* "$CYBERCP_ROOT/websiteFunctions/website.py" \
  "$CYBERCP_ROOT/websiteFunctions/templates/websiteFunctions/WPsitesList.html" > "$backup_dir/SHA256SUMS"
printf '%s\n' "$CYBERCP_ROOT" > "$backup_dir/CYBERCP_ROOT"

if command -v systemctl >/dev/null && systemctl list-unit-files lscpd.service >/dev/null 2>&1; then
  systemctl restart lscpd
  systemctl is-active --quiet lscpd
fi

echo "Installed successfully. Backup: $backup_dir"
echo "Run: $SCRIPT_DIR/verify.sh"
