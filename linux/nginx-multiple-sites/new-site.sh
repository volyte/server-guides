#!/usr/bin/env bash
# Add one website to Nginx: its folder, its server block, enable, test, reload.
# Usage: sudo ./new-site.sh example.net          (PHP site, uses the shared PHP-FPM)
#        sudo ./new-site.sh example.org static   (plain HTML site)
# Safe to run twice: an existing folder, page or Nginx file is left as it is.
set -euo pipefail

DOMAIN="${1:-}"
TYPE="${2:-php}"

if [ "$(id -u)" -ne 0 ]; then echo "Run it with sudo." >&2; exit 1; fi
if ! [[ "$DOMAIN" =~ ^[a-z0-9.-]+\.[a-z]{2,}$ ]]; then
  echo "Usage: sudo ./new-site.sh example.net [php|static]" >&2; exit 1
fi
if [ "$TYPE" != "php" ] && [ "$TYPE" != "static" ]; then
  echo "The second word must be php or static." >&2; exit 1
fi

ROOT="/var/www/${DOMAIN}"
CONF="/etc/nginx/sites-available/${DOMAIN}"
LINK="/etc/nginx/sites-enabled/${DOMAIN}"

PHP_SOCK=""
if [ "$TYPE" = "php" ]; then
  PHP_SOCK="$(find /run/php -maxdepth 1 -name 'php*-fpm.sock' 2>/dev/null | sort | head -n 1 || true)"
  if [ -z "$PHP_SOCK" ]; then
    echo "No PHP-FPM socket in /run/php. Install php-fpm first, or add the site as static." >&2; exit 1
  fi
  # shellcheck disable=SC2016  # $args is for Nginx, not the shell
  TRY='/index.php?$args'
else
  TRY='=404'
fi

# 1. The site's folder, with a test page if it's empty
mkdir -p "$ROOT"
if [ ! -e "$ROOT/index.php" ] && [ ! -e "$ROOT/index.html" ]; then
  echo "<h1>${DOMAIN} works</h1>" > "$ROOT/index.html"
fi
chown -R www-data:www-data "$ROOT"

# 2. The site's Nginx server block (never overwrites an existing one)
if [ -e "$CONF" ]; then
  echo "$CONF already exists, leaving it unchanged."
else
  {
    cat <<EOF
server {
    listen 80;
    listen [::]:80;
    server_name ${DOMAIN} www.${DOMAIN};
    root ${ROOT};
    index index.php index.html;

    access_log /var/log/nginx/${DOMAIN}.access.log;
    error_log  /var/log/nginx/${DOMAIN}.error.log;

    location / {
        try_files \$uri \$uri/ ${TRY};
    }
EOF
    if [ "$TYPE" = "php" ]; then
      cat <<EOF

    location ~ \.php\$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:${PHP_SOCK};
    }
EOF
    fi
    cat <<'EOF'

    location ~ /\.(?!well-known) { deny all; }
}
EOF
  } > "$CONF"
  echo "Created $CONF"
fi

# 3. Enable it, test, and reload (switch it off again if the test fails)
ln -sf "$CONF" "$LINK"
if ! nginx -t; then
  rm -f "$LINK"
  echo "Nginx test failed, so ${DOMAIN} was switched off again. Fix $CONF and run this script again." >&2
  exit 1
fi
systemctl reload nginx

echo "Done. Next, free SSL: sudo certbot --nginx -d ${DOMAIN} -d www.${DOMAIN}"
