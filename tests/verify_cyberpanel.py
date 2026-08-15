#!/usr/bin/env python3
import json
import os
import sys

cybercp_root = os.environ.get('CYBERCP_ROOT', '/usr/local/CyberCP')
sys.path.insert(0, cybercp_root)
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'CyberCP.settings')

import django

django.setup()

from loginSystem.models import Administrator
from websiteFunctions.models import WPSites
from websiteFunctions.website import WebsiteManager


admin = Administrator.objects.filter(type=1).order_by('id').first()
if not admin:
    raise SystemExit('FAIL: no CyberPanel administrator found')

manager = WebsiteManager()
failed = False
for site in WPSites.objects.select_related('owner').order_by('id'):
    print('Checking', site.owner.domain + '...', flush=True)
    results = {}
    payloads = {}
    for label, method in (
        ('core', manager.FetchWPdata),
        ('plugins', manager.GetCurrentPlugins),
        ('themes', manager.GetCurrentThemes),
    ):
        payload = json.loads(method(admin.id, {'WPid': site.id}).content)
        payloads[label] = payload
        results[label] = payload.get('status') == 1
        if not results[label]:
            print('ERROR', site.owner.domain, label, payload.get('error_message'), flush=True)
            failed = True

    data = payloads['core'].get('ret_data', {})
    print(
        site.owner.domain,
        'PHP=' + str(data.get('phpVersion')),
        'WP=' + str(data.get('version')),
        'core=' + str(results['core']),
        'plugins=' + str(results['plugins']),
        'themes=' + str(results['themes']),
        flush=True,
    )

if failed:
    raise SystemExit(1)
