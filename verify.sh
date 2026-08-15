#!/usr/bin/env bash
set -euo pipefail

CYBERCP_ROOT="${CYBERCP_ROOT:-/usr/local/CyberCP}"

[[ -x "$CYBERCP_ROOT/bin/python" ]] || { echo "CyberPanel Python not found." >&2; exit 1; }
[[ "$(readlink -f /usr/bin/wp 2>/dev/null || true)" == /usr/local/bin/wp ]] || {
  echo "FAIL: /usr/bin/wp does not resolve to /usr/local/bin/wp" >&2
  exit 1
}

cd "$CYBERCP_ROOT"
"$CYBERCP_ROOT/bin/python" manage.py shell <<'PY'
import json
from loginSystem.models import Administrator
from websiteFunctions.models import WPSites
from websiteFunctions.website import WebsiteManager

admin = Administrator.objects.filter(type=1).order_by('id').first()
if not admin:
    raise SystemExit('FAIL: no CyberPanel administrator found')

manager = WebsiteManager()
failed = False
for site in WPSites.objects.select_related('owner').order_by('id'):
    results = {}
    for label, method in (
        ('core', manager.FetchWPdata),
        ('plugins', manager.GetCurrentPlugins),
        ('themes', manager.GetCurrentThemes),
    ):
        payload = json.loads(method(admin.id, {'WPid': site.id}).content)
        results[label] = payload.get('status') == 1
        if not results[label]:
            print('ERROR', site.owner.domain, label, payload.get('error_message'))
            failed = True
    core = json.loads(manager.FetchWPdata(admin.id, {'WPid': site.id}).content)
    data = core.get('ret_data', {})
    print(site.owner.domain, 'PHP=' + str(data.get('phpVersion')), 'WP=' + str(data.get('version')),
          'core=' + str(results['core']), 'plugins=' + str(results['plugins']), 'themes=' + str(results['themes']))

if failed:
    raise SystemExit(1)
PY

echo "Verification passed."
