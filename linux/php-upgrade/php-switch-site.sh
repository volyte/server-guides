#!/usr/bin/env bash
# Move ONE Nginx site to another PHP-FPM version (Ubuntu/Debian socket names).
# It backs up the site's config, tests Nginx, and undoes the change if the test fails.
# Usage:     sudo bash php-switch-site.sh example.com 8.2 8.4
# Go back:   sudo bash php-switch-site.sh example.com 8.4 8.2
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then echo "Run it with sudo." >&2; exit 1; fi
if [ "$#" -ne 3 ] || [[ "$1" == */* ]] || ! [[ "$2" =~ ^[0-9]\.[0-9]$ && "$3" =~ ^[0-9]\.[0-9]$ ]]; then
  echo "Usage: sudo bash php-switch-site.sh example.com 8.2 8.4" >&2; exit 1
fi

CONF="/etc/nginx/sites-available/$1"
FROM="/run/php/php$2-fpm.sock"
TO="/run/php/php$3-fpm.sock"

if [ ! -f "$CONF" ]; then echo "$CONF not found." >&2; exit 1; fi
if [ ! -S "$TO" ]; then echo "$TO not found. Is php$3-fpm installed and running?" >&2; exit 1; fi
if ! grep -qF "$FROM" "$CONF"; then echo "$CONF doesn't use $FROM. Nothing changed." >&2; exit 1; fi

mkdir -p /root/nginx-backup
BACKUP="/root/nginx-backup/$1.$(date +%Y%m%d-%H%M%S)"
cp -p "$CONF" "$BACKUP"
sed -i "s#${FROM//./\\.}#$TO#g" "$CONF"

if ! nginx -t; then
  cp -p "$BACKUP" "$CONF"
  echo "The Nginx test failed, so the old config is back. Nothing was reloaded." >&2
  exit 1
fi
systemctl reload nginx
echo "$1 now uses PHP $3. Backup of the old config: $BACKUP"
