# Server Guides by Volyte

Ready-to-use scripts, config files and checklists for setting up a Linux or Windows VPS. Each folder goes with a full step-by-step guide on the [Volyte blog](https://volyte.com/blog), which explains every step in plain English.

Maintained by the Volyte team.

## Guides

| Folder | What it does | Full guide |
|---|---|---|
| [`linux/secure-new-vps`](linux/secure-new-vps) | The first security steps on a new Ubuntu or Debian VPS: updates, a sudo user, firewall, Fail2ban, automatic security updates, no root or password login | [Secure Your Linux VPS in 10 Minutes: 8 First Steps](https://volyte.com/blog/secure-linux-vps) |
| [`linux/n8n-docker`](linux/n8n-docker) | Self-host n8n with Docker Compose behind Caddy, with free HTTPS and a backup script | [How to Install n8n on a VPS (Docker + Free HTTPS)](https://volyte.com/blog/install-n8n-on-vps) |
| [`linux/nodejs-pm2-nginx`](linux/nodejs-pm2-nginx) | Run several Node.js apps on one VPS: PM2 config with a memory limit per app, an Nginx site per domain with WebSockets, and free SSL with Certbot | [How to Run Multiple Node.js Apps on One VPS (PM2 + Nginx + Free SSL)](https://volyte.com/blog/nodejs-pm2-nginx-vps) |
| [`linux/ollama-open-webui`](linux/ollama-open-webui) | A private AI chatbot for your team: Ollama with open models, Open WebUI in Docker, Nginx and free SSL, with CPU sizing and Ollama kept private | [How to Run Your Own Private AI Chatbot on a VPS (Ollama + Open WebUI)](https://volyte.com/blog/private-ai-chatbot-ollama-vps) |
| [`linux/nginx-multiple-sites`](linux/nginx-multiple-sites) | Host several websites on one VPS: an Nginx server block and folder per domain, a catch-all for unknown domains, free SSL for each, and a script that adds the next site | [How to Host Multiple Websites on One VPS with Nginx (Free SSL for Each)](https://volyte.com/blog/host-multiple-websites-nginx-vps) |
| [`linux/cpanel-hardening`](linux/cpanel-hardening) | Secure a cPanel & WHM server in 9 steps: updates, cPHulk, two-factor login, CSF, ModSecurity, services, client accounts, SSL on the logins, remote backups, plus a read-only check script | [How to Secure a cPanel & WHM Server: 9 Hardening Steps](https://volyte.com/blog/harden-cpanel-whm-server) |
| [`linux/uptime-kuma`](linux/uptime-kuma) | Free website monitoring on your own VPS: Uptime Kuma in Docker on 127.0.0.1 only, an Nginx site with WebSockets and free SSL, alerts by Telegram or email, SSL-expiry checks and a status page | [How to Monitor Your Websites for Free with Uptime Kuma on a VPS](https://volyte.com/blog/uptime-kuma-website-monitoring-vps) |
| [`linux/nextcloud`](linux/nextcloud) | Your own private cloud drive: the official Nextcloud All-in-One in Docker with the admin page on 127.0.0.1 only, free SSL, two-factor login, safe share links and encrypted backups on another server | [How to Set Up Nextcloud on a VPS: Your Own Private Google Drive](https://volyte.com/blog/nextcloud-storage-vps) |
| [`linux/php-upgrade`](linux/php-upgrade) | Move from PHP 8.2 to a newer version one site at a time: a read-only check of versions, sockets and missing extensions, and a script that switches one Nginx site and undoes the change if the test fails | [How to Upgrade PHP 8.2 on Your VPS Without Breaking Your Site](https://volyte.com/blog/upgrade-php-version-vps) |
| [`windows/iis-website`](windows/iis-website) | Host a website on Windows Server with IIS: one PowerShell script plus an HTTPS redirect `web.config` | [How to Host a Website on Windows VPS with IIS (Free SSL)](https://volyte.com/blog/host-website-windows-vps-iis) |
| [`windows/ftp-server-iis`](windows/ftp-server-iis) | A secure FTP (FTPS) login for one website folder: FTP role, FTP user, passive ports, firewall, Require SSL, in one PowerShell script | [How to Set Up a Secure FTP Server on a Windows VPS (IIS + FTPS)](https://volyte.com/blog/ftp-server-windows-vps-iis) |
| [`windows/patch-check`](windows/patch-check) | A read-only check after every Microsoft update: build, last update, last boot, restart pending, IIS and .NET version, with a one-line verdict. Changes nothing. | [Security News, 12 December 2026: Emergency IIS Patch and December Windows Server Updates](https://volyte.com/blog/iis-windows-security-december-2026) |
| [`windows/move-sql-server`](windows/move-sql-server) | Move a SQL Server database to a new server with backup and restore: version and size check, verified backup, restore with `MOVE`, fixing the logins, and a data check, in five SQL scripts | [How to Move a SQL Server Database to a New Windows VPS](https://volyte.com/blog/move-sql-server-database-windows-vps) |
| [`security-check`](security-check) | A 10-minute, read-only security check for Linux and Windows servers: open ports, failed logins, users, missing updates, firewall and last backup, with one script for each system | [Is Your Server Safe? A 10-Minute Security Check for Linux and Windows](https://volyte.com/blog/10-minute-server-security-check) |
| [`dns/point-domain-to-vps`](dns/point-domain-to-vps) | A checklist for pointing your domain to a server without breaking email | [How to Point Your Domain to Your VPS (DNS A Record + Free SSL)](https://volyte.com/blog/point-domain-to-vps) |

## Before you run anything

- **Read the script first.** Every script is short and commented. Don't run code from the internet that you haven't read, including ours.
- **Take a snapshot** of your server first, so you can roll back if something goes wrong.
- **Use example values carefully:** replace `example.com`, `n8n.example.com` and `203.0.113.25` with your own domain and IP.
- Written for Ubuntu 22.04/24.04, Debian 12 and Windows Server 2019/2022/2025.

## Need a server?

[Linux VPS](https://volyte.com/linux-vps) and [Windows VPS](https://volyte.com/windows-vps) from Volyte run on NVMe storage, in Mumbai, Europe or the US, with the same price at renewal. Our team helps 24/7 in Hindi and English.

## Found a mistake?

Open an issue or a pull request. Corrections are welcome.

## Licence

[MIT](LICENSE). Free to use, copy and change.
