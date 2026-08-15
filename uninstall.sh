#!/usr/bin/env bash
set -euo pipefail

BACKUP_ROOT="${BACKUP_ROOT:-/root/cyberpanel-local-patches}"
backup_dir="${1:-}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this script as root." >&2
  exit 1
fi

if [[ -z "$backup_dir" ]]; then
  backup_dir="$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d -name 'wp-cyberpanel-*' -print | sort | tail -1)"
fi

[[ -n "$backup_dir" && -d "$backup_dir/original" ]] || { echo "Backup not found." >&2; exit 1; }
CYBERCP_ROOT="$(<"$backup_dir/CYBERCP_ROOT")"

cp -a "$CYBERCP_ROOT/websiteFunctions/website.py" "$backup_dir/website.py.before-uninstall"
cp -a "$CYBERCP_ROOT/websiteFunctions/templates/websiteFunctions/WPsitesList.html" \
  "$backup_dir/WPsitesList.html.before-uninstall"
install -o root -g root -m 0644 "$backup_dir/original/website.py" \
  "$CYBERCP_ROOT/websiteFunctions/website.py"
install -o root -g root -m 0644 "$backup_dir/original/WPsitesList.html" \
  "$CYBERCP_ROOT/websiteFunctions/templates/websiteFunctions/WPsitesList.html"

if [[ -f "$backup_dir/created-wp-symlink" && -L /usr/bin/wp && "$(readlink -f /usr/bin/wp)" == /usr/local/bin/wp ]]; then
  unlink /usr/bin/wp
fi

"$CYBERCP_ROOT/bin/python" -m py_compile "$CYBERCP_ROOT/websiteFunctions/website.py"
if command -v systemctl >/dev/null && systemctl list-unit-files lscpd.service >/dev/null 2>&1; then
  systemctl restart lscpd
fi
echo "Restored backup: $backup_dir"
