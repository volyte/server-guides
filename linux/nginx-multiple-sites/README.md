# Host multiple websites on one VPS with Nginx (free SSL for each)

Several websites on one Linux server: each domain gets its own Nginx server block, its own folder and its own logs, PHP sites share one PHP-FPM, and Let's Encrypt gives every domain free HTTPS that renews itself. Full guide with every step explained: **[How to Host Multiple Websites on One VPS with Nginx (Free SSL for Each)](https://volyte.com/blog/host-multiple-websites-nginx-vps)**

## What you need

- A Linux VPS with Ubuntu 24.04 (22.04 and Debian 12 work the same; only the PHP version number changes), and a user with sudo rights.
- A secured server ([first security steps](../secure-new-vps)).
- Each domain's A record (and `www`) pointing to the server's IP. ([How to point a domain to your VPS](https://volyte.com/blog/point-domain-to-vps))

## Files

| File | What it is |
|---|---|
| [`example.com.conf`](example.com.conf) | Server block for a PHP site (WordPress or any PHP app), using the shared PHP-FPM |
| [`example.net.conf`](example.net.conf) | Server block for a plain HTML site, without PHP |
| [`catch-all.conf`](catch-all.conf) | Default server that answers nothing for unknown domains or the bare IP, over HTTP and HTTPS |
| [`new-site.sh`](new-site.sh) | Adds the next site in one command: folder, server block (PHP or static), enable, test, reload |

## Set it up

Take a snapshot first.

```bash
# 1. Nginx and PHP-FPM (skip the PHP packages if none of your sites use PHP)
sudo apt update
sudo apt install -y nginx php-fpm php-mysql php-curl php-gd php-intl php-mbstring php-xml php-zip
ls /run/php/                       # note the socket, e.g. php8.3-fpm.sock

# 2. Web ports
sudo ufw allow 'Nginx Full'

# 3. One folder per site
sudo mkdir -p /var/www/example.com /var/www/example.net
sudo chown -R www-data:www-data /var/www/example.com /var/www/example.net

# 4. Server blocks (copy the files from this folder, then edit the domains)
sudo cp example.com.conf /etc/nginx/sites-available/example.com
sudo cp example.net.conf /etc/nginx/sites-available/example.net
sudo cp catch-all.conf  /etc/nginx/sites-available/catch-all
sudo rm -f /etc/nginx/sites-enabled/default
sudo ln -s /etc/nginx/sites-available/example.com /etc/nginx/sites-enabled/
sudo ln -s /etc/nginx/sites-available/example.net /etc/nginx/sites-enabled/
sudo ln -s /etc/nginx/sites-available/catch-all  /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx

# 5. Free SSL for each domain
sudo apt install -y certbot python3-certbot-nginx
sudo certbot --nginx -d example.com -d www.example.com
sudo certbot --nginx -d example.net -d www.example.net
sudo certbot renew --dry-run
```

On Ubuntu 22.04, the packaged Nginx (1.18) doesn't know `ssl_reject_handshake`, so `nginx -t` fails on `catch-all.conf`. There, delete the second `server { ... }` block (the one on port 443) from `catch-all.conf`; the HTTP catch-all still works. Check your version with `nginx -v` (1.19.4 or newer is fine).

In `example.com.conf`, the `fastcgi_pass` line must match the socket from step 1 (`php8.3-fpm.sock` on Ubuntu 24.04, `php8.1-fpm.sock` on 22.04).

## Add the next site

```bash
chmod +x new-site.sh
sudo ./new-site.sh example.org            # PHP site
sudo ./new-site.sh example.org static     # plain HTML site
sudo certbot --nginx -d example.org -d www.example.org
```

The script is safe to run twice: it never overwrites an existing folder, page or server block, and if `nginx -t` fails it switches the new site off again.

## How many sites can one VPS host?

There's no fixed number. It depends on traffic and on how heavy each site is. Watch `htop` and `free -h` at busy times and check each site's access log. When RAM stays high, raise `pm.max_children` in `/etc/php/8.3/fpm/pool.d/www.conf` (about 60–80 MB per PHP process) or move up a plan.

## Checklist

- [ ] Nginx and PHP-FPM installed, socket name noted
- [ ] Ports 80 and 443 open in the firewall
- [ ] One folder per site under `/var/www`, owned by `www-data`
- [ ] One server block per domain, with and without `www` in `server_name`
- [ ] Default site removed, catch-all enabled
- [ ] `nginx -t` passes
- [ ] SSL on every domain, `certbot renew --dry-run` passes

## Common errors

| Error | Fix |
|---|---|
| A domain shows the wrong site | A typo in `server_name`, or the site isn't linked in `sites-enabled`. The catch-all makes mistakes show nothing instead of another site. |
| 502 Bad Gateway on a PHP site | The socket in `fastcgi_pass` doesn't match. Check `ls /run/php/`, fix the line, then `sudo nginx -t && sudo systemctl reload nginx`. |
| 403 Forbidden | No `index.php` or `index.html` in the folder, or wrong ownership. Run `sudo chown -R www-data:www-data /var/www/example.com`. |
| PHP code downloads instead of running | The `location ~ \.php$` block is missing from that site's server block. |
| Certbot can't get a certificate | The domain or its `www` doesn't point to this server yet, or port 80 is closed. Check with `dig +short example.com`. |
| A site is slow when another is busy | The shared PHP-FPM ran out of processes or the server is short of RAM. Check `free -h` and raise `pm.max_children` or the plan. |

For Node.js apps next to these sites, see [`../nodejs-pm2-nginx`](../nodejs-pm2-nginx). Installing WordPress in one of the folders: [How to Install WordPress on a VPS](https://volyte.com/blog/install-wordpress-on-vps).

A [Volyte Linux VPS](https://volyte.com/linux-vps) runs on NVMe storage in Mumbai, Europe or the US, handed over hardened with a firewall set up, with DDoS protection and the same price at renewal.
