#!/usr/bin/env bash
# 10-minute security check for a Linux server. Read-only: it changes nothing.
# Usage: sudo bash linux-security-check.sh [backup-folder]
set -u
BACKUPS="${1:-/backups}"
if [ "$(id -u)" -ne 0 ]; then echo "Run it with sudo." >&2; exit 1; fi

echo "== 1. Ports open to the network"
ss -tulnH | awk '{print $1, $5}' | grep -vE ' (127\.|\[::1\])' | sort -u

echo; echo "== 2. Failed SSH logins in the last 24 hours, and the last successful logins"
if ! command -v journalctl >/dev/null; then echo "COULD NOT CHECK: no journalctl here"; fi
F="$(journalctl --since '24 hours ago' -t sshd -t sshd-session --no-pager 2>/dev/null | grep -cE 'Failed password|Invalid user')"
echo "Failed: $F"
last -n 10 -w 2>/dev/null || echo "The 'last' command isn't installed here."

echo; echo "== 3. Who can log in, and who is an administrator"
echo "Accounts with a login shell:"
awk -F: '$7 !~ /(nologin|false|sync|shutdown|halt)$/ {print "  " $1 " (uid " $3 ")"}' /etc/passwd
echo "Administrators:"; getent group sudo wheel | awk -F: '{print "  " $1 ": " $4}'
echo "Accounts with uid 0 (only root should be here):"; awk -F: '$3 == 0 {print "  " $1}' /etc/passwd

echo; echo "== 4. Missing updates, and a waiting restart"
if command -v apt >/dev/null; then
  echo "Packages to update: $(apt list --upgradable 2>/dev/null | grep -c upgradable)"
  if [ -f /var/run/reboot-required ]; then echo "RESTART NEEDED"; fi
elif command -v dnf >/dev/null; then
  echo "Packages to update: $(dnf -q check-update 2>/dev/null | grep -cE '\.(x86_64|noarch|aarch64) ')"
fi
echo "Running kernel: $(uname -r)"

echo; echo "== 5. Firewall"
if command -v ufw >/dev/null; then ufw status | head -n 1; fi
if command -v csf >/dev/null; then csf -v | head -n 1; fi
if command -v firewall-cmd >/dev/null; then echo "firewalld: $(firewall-cmd --state 2>&1)"; fi

echo; echo "== 6. Newest files in $BACKUPS"
if [ -d "$BACKUPS" ]; then
  find "$BACKUPS" -type f -printf '%TY-%Tm-%Td %TH:%TM  %s bytes  %p\n' | sort -r | head -n 5
else
  echo "$BACKUPS not found. Run again with your own folder: sudo bash $0 /path/to/backups"
fi
