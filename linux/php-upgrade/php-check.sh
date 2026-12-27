#!/usr/bin/env bash
# Read-only: shows which PHP versions are installed, which one each Nginx site
# uses, and which extensions a new version is missing. It changes nothing.
# Usage: sudo bash php-check.sh            (overview)
#        sudo bash php-check.sh 8.2 8.4    (also compare extensions, Ubuntu/Debian)
set -u

OLD="${1:-}"
NEW="${2:-}"

list_ext() { "php$1" -m | grep -v '^\[' | sed '/^$/d' | LC_ALL=C sort -u; }

echo "== Command line PHP (used by cron jobs and WP-CLI)"
php -v 2>/dev/null | head -n 1 || echo "no php command found"

echo
echo "== PHP-FPM services"
systemctl list-units --type=service --all --no-legend --plain 'php*fpm*' 2>/dev/null | awk '{print "  " $1 "  " $3}'

echo
echo "== PHP socket used by each Nginx site"
grep -RHE '^[[:space:]]*fastcgi_pass' /etc/nginx/sites-enabled /etc/nginx/conf.d /etc/nginx/default.d 2>/dev/null |
  sed -E 's/:[[:space:]]*fastcgi_pass[[:space:]]+/  ->  /; s/;.*$//; s/^/  /'

if [ -n "$OLD" ] && [ -n "$NEW" ]; then
  echo
  for v in "$OLD" "$NEW"; do
    if ! command -v "php$v" >/dev/null 2>&1; then echo "php$v is not installed yet"; exit 1; fi
  done
  echo "== Extensions in PHP $OLD that are missing in PHP $NEW"
  MISSING="$(LC_ALL=C comm -23 <(list_ext "$OLD") <(list_ext "$NEW") | sed 's/^/  /')"
  echo "${MISSING:-  none}"
fi
