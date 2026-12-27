# Upgrade PHP 8.2 on a VPS, one site at a time

Install the new PHP version next to the old one, move one website, test it, and switch back if something breaks. Full guide with every step explained, including AlmaLinux, Rocky Linux and cPanel: **[How to Upgrade PHP 8.2 on Your VPS Without Breaking Your Site](https://volyte.com/blog/upgrade-php-version-vps)**

PHP 8.2 security support ends on 31 December 2026 ([supported versions](https://www.php.net/supported-versions.php)). Some distributions, such as Debian 12, keep patching their own PHP 8.2 packages for longer.

## What's here

| File | What it does |
|---|---|
| `php-check.sh` | Read-only. Shows the installed PHP versions, the socket each Nginx site uses, and the extensions the new version is missing |
| `php-switch-site.sh` | Moves **one** site to another PHP-FPM version. Backs up the config, runs `nginx -t`, and undoes the change if the test fails |

Both are for **Ubuntu and Debian with Nginx**, PHP-FPM, and one config file per site in `/etc/nginx/sites-available`. Read them before you run them, and try them on a test server or your least important site first.

## Before you start

- Take a snapshot of the server.
- Back up the site's files and database.
- Update the app, plugins and themes while you're still on the old version.

## Add the PHP repository

PHP 8.4 comes from [packages.sury.org](https://packages.sury.org/), the repository of Debian's PHP maintainer.

**If you don't have it yet,** download the setup script, read it, then run it:

```bash
curl -sSLo add-php-repo.sh https://packages.sury.org/php/README.txt
less add-php-repo.sh
sudo sh add-php-repo.sh
```

**If you use the old `ondrej/php` PPA** (Ubuntu 22.04 or 24.04), it is frozen and gets no more updates. Move to the new repository; your installed PHP stays as it is:

```bash
sudo apt update
sudo apt install debsuryorg-repository-php
sudo add-apt-repository --remove ppa:ondrej/php
sudo apt update
```

Once this repository is on the server, `apt upgrade` also takes newer builds of your existing PHP packages from it.

## Steps

```bash
# 1. Install the new version next to the old one (add the extensions your sites need)
sudo apt install php8.4-fpm php8.4-cli php8.4-mysql php8.4-curl php8.4-gd php8.4-intl php8.4-mbstring php8.4-xml php8.4-zip php8.4-opcache

# 2. Keep cron jobs on 8.2 until you've finished
sudo update-alternatives --set php /usr/bin/php8.2

# 3. Compare the two versions
sudo bash php-check.sh 8.2 8.4

# 4. Move one site, then test it
sudo bash php-switch-site.sh example.com 8.2 8.4

# Problem? Move it back
sudo bash php-switch-site.sh example.com 8.4 8.2
```

The new version starts with its own default settings. If you raised `upload_max_filesize`, `post_max_size`, `memory_limit` or `pm.max_children`, set them again for 8.4 and restart `php8.4-fpm`.

Config backups are saved in `/root/nginx-backup`.

## Checklist

- [ ] Snapshot and database backup taken
- [ ] No missing extensions in `php-check.sh`
- [ ] Custom PHP settings carried over
- [ ] One site moved and tested: pages, forms, login, uploads, checkout
- [ ] Error log checked for "Fatal error"
- [ ] Cron jobs checked with the new version
- [ ] Old version removed only after one to two weeks without errors

## Errors

| What you see | Fix |
|---|---|
| `502 Bad Gateway` | The new PHP-FPM isn't running, or the socket name is wrong: `systemctl status php8.4-fpm`, `ls /run/php/` |
| "Call to undefined function" | An extension is missing: install it for the new version and restart PHP-FPM |
| White page or "critical error" | Usually an old plugin or theme. The error log names the file |
| Uploads fail that worked before | The limits are back at their defaults: set them again |

Need a server to test on? A [Volyte Linux VPS](https://volyte.com/linux-vps) runs on NVMe storage in Mumbai, Europe or the US, with full root access, snapshots and the same price at renewal.
