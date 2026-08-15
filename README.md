# wp-cyberpanel

Upgrade-aware fixes for the CyberPanel WordPress Toolkit site list.

This package fixes a failure mode where CyberPanel calls `/usr/bin/wp` even though WP-CLI is installed at `/usr/local/bin/wp`. The failed core request can leave WordPress, plugin, and theme fields at `Loading...`, while the UI incorrectly falls back to `PHP 7.4`.

## What it changes

- Adds the compatibility symlink `/usr/bin/wp -> /usr/local/bin/wp` when the former is missing, while preserving an existing executable WP-CLI file.
- Uses the installed WP-CLI path in the affected backend endpoints.
- Adds 30-second WP-CLI timeouts and validates core, plugin, and theme output.
- Removes the misleading PHP 7.4 fallback.
- Loads core, plugins, and themes independently so one failure cannot leave all cards spinning.
- Backs up modified files and refuses patches that do not match the installed CyberPanel source.

## Install

Review the scripts and patches first, then run as root:

```bash
git clone https://github.com/trinh2u/wp-cyberpanel.git
cd wp-cyberpanel
sudo ./install.sh
sudo ./verify.sh
```

The default CyberPanel root is `/usr/local/CyberCP`. Override it when needed:

```bash
sudo CYBERCP_ROOT=/custom/CyberCP ./install.sh
```

## Uninstall

Restore the most recent backup:

```bash
sudo ./uninstall.sh
```

Or supply a specific backup directory:

```bash
sudo ./uninstall.sh /root/cyberpanel-local-patches/wp-cyberpanel-YYYYMMDD-HHMMSS
```

## CyberPanel upgrades

CyberPanel upgrades may overwrite `website.py` and `WPsitesList.html`. The symlink normally survives, but source patches may not. After an upgrade, run:

```bash
sudo ./verify.sh
sudo ./install.sh
```

The installer performs a dry run first. If the new CyberPanel source is incompatible, it exits without modifying source files. Do not force an old patch onto a new release; open an issue with the CyberPanel version and rejected hunk.

## Compatibility

The initial patch was built and verified against the CyberPanel source present on 2026-08-15. Because CyberPanel source changes over time, compatibility is deliberately checked at install time.

## Security

The repository contains no server IPs, domains, credentials, SSH keys, database contents, or complete CyberPanel source files. Commands are executed under each website's configured external-app user and selected PHP binary, matching CyberPanel's existing behavior.

## License

MIT. The patch files contain only the minimal context necessary to apply the fix; CyberPanel remains subject to its own license.
