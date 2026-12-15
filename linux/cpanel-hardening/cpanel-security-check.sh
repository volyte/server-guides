#!/usr/bin/env bash
# Read-only security check for a cPanel & WHM server. It changes nothing.
# Usage: sudo bash cpanel-security-check.sh
set -u

if [ "$(id -u)" -ne 0 ]; then echo "Run it as root (sudo)." >&2; exit 1; fi

ok()   { printf '  [OK]    %s\n' "$1"; }
warn() { printf '  [CHECK] %s\n' "$1"; }

echo "cPanel & WHM security check on $(hostname -f 2>/dev/null || hostname)"
echo

# 1. cPanel version and update tier
if [ -x /usr/local/cpanel/cpanel ]; then
  ok "cPanel version: $(/usr/local/cpanel/cpanel -V 2>/dev/null)"
else
  warn "cPanel not found in /usr/local/cpanel"
fi
TIER="$(grep -E '^CPANEL=' /etc/cpupdate.conf 2>/dev/null | cut -d= -f2)"
UPDATES="$(grep -E '^UPDATES=' /etc/cpupdate.conf 2>/dev/null | cut -d= -f2)"
if [ -n "$TIER" ]; then ok "Update tier: $TIER"; else warn "Update tier not found in /etc/cpupdate.conf"; fi
if [ "$UPDATES" = "never" ] || [ "$UPDATES" = "manual" ]; then
  warn "Automatic cPanel updates are set to '$UPDATES' (WHM: Server Configuration > Update Preferences)"
elif [ -n "$UPDATES" ]; then
  ok "Automatic cPanel updates: $UPDATES"
fi

# 2. cPHulk brute-force protection
if systemctl is-active --quiet cphulkd 2>/dev/null; then
  ok "cPHulk is running"
else
  warn "cPHulk is not running (WHM: Security Center > cPHulk Brute Force Protection)"
fi

# 3. Firewall: CSF and its login failure daemon (lfd)
if command -v csf >/dev/null 2>&1; then
  ok "CSF: $(csf -v 2>/dev/null | head -n 1)"
  if grep -qE '^TESTING *= *"1"' /etc/csf/csf.conf 2>/dev/null; then
    warn "CSF is still in TESTING mode (set TESTING = \"0\" in /etc/csf/csf.conf, then csf -r)"
  fi
  if systemctl is-active --quiet lfd 2>/dev/null; then ok "lfd is running"; else warn "lfd is not running"; fi
else
  warn "CSF is not installed. Check that another firewall is active."
fi

# 4. ModSecurity
if ls /etc/apache2/conf.d/modsec* >/dev/null 2>&1; then
  ok "ModSecurity config found in /etc/apache2/conf.d"
else
  warn "ModSecurity not found (WHM: Security Center > ModSecurity Vendors)"
fi

# 5. SSH login settings
SSHD="$(sshd -T 2>/dev/null)"
if echo "$SSHD" | grep -q '^passwordauthentication no'; then
  ok "SSH password login is off (keys only)"
else
  warn "SSH password login is on (WHM: Security Center > SSH Password Authorization Tweak, after adding a key)"
fi
PORT="$(echo "$SSHD" | awk '/^port /{print $2; exit}')"
[ -n "$PORT" ] && ok "SSH port: $PORT"

# 6. Backups
if grep -qE "^BACKUPENABLE: *'?yes" /var/cpanel/backups/config 2>/dev/null; then
  ok "cPanel backups are enabled"
else
  warn "cPanel backups look disabled (WHM: Backup > Backup Configuration)"
fi

# 7. Last reboot and pending OS updates
ok "Up since: $(uptime -s 2>/dev/null)"
if command -v dnf >/dev/null 2>&1; then
  N="$(dnf -q check-update 2>/dev/null | grep -cE '^[[:alnum:]]')"
  if [ "$N" -gt 0 ]; then warn "$N OS packages can be updated (dnf -y update)"; else ok "No OS updates pending"; fi
elif command -v apt-get >/dev/null 2>&1; then
  N="$(apt-get -s upgrade 2>/dev/null | grep -c '^Inst ')"
  if [ "$N" -gt 0 ]; then warn "$N OS packages can be updated (apt-get upgrade)"; else ok "No OS updates pending"; fi
fi

echo
echo "Done. For the full list, open WHM: Security Center > Security Advisor."
