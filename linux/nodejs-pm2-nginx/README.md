# Run multiple Node.js apps on one VPS (PM2 + Nginx + free SSL)

Several Node.js apps on one Linux server: PM2 keeps every app running and brings it back after a crash or reboot, Nginx sends each domain to the right app, and Let's Encrypt adds free HTTPS that renews itself. Full guide with every step explained: **[How to Run Multiple Node.js Apps on One VPS (PM2 + Nginx + Free SSL)](https://volyte.com/blog/nodejs-pm2-nginx-vps)**

## What you need

- A Linux VPS with Ubuntu 24.04 (Debian 12 works the same), and a user with sudo rights, not root.
- A secured server ([first security steps](../../linux/secure-new-vps)).
- One domain or subdomain per app, each with an A record pointing to the server. ([How to point a domain to your VPS](https://volyte.com/blog/point-domain-to-vps))

## Files

| File | What it is |
|---|---|
| [`ecosystem.config.js`](ecosystem.config.js) | PM2 config for all your apps: one entry each, own port, memory limit |
| [`nginx-site.conf`](nginx-site.conf) | Nginx site for one app, with WebSocket support and the real visitor IP |

## Set it up

Take a snapshot first.

```bash
# 1. Node.js LTS (use nvm instead if apps need different versions)
curl -fsSL https://deb.nodesource.com/setup_lts.x | sudo -E bash -
sudo apt install -y nodejs

# 2. One folder per app
mkdir -p ~/apps && cd ~/apps
git clone https://github.com/your-company/shop-api.git
cd shop-api && npm ci --omit=dev && cd ..

# 3. PM2 with ecosystem.config.js from this folder (edit names, paths, ports)
sudo npm install -g pm2
pm2 start ecosystem.config.js
pm2 list

# 4. Back after a reboot
pm2 startup        # run the command it prints
pm2 save
pm2 install pm2-logrotate

# 5. Nginx, with only the web ports open (app ports stay closed)
sudo apt install -y nginx
sudo ufw allow 'Nginx Full'

# 6. One site per domain, using nginx-site.conf from this folder
sudo nano /etc/nginx/sites-available/api.example.com
sudo ln -s /etc/nginx/sites-available/api.example.com /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx

# 7. Free SSL per domain, renewed automatically
sudo apt install -y certbot python3-certbot-nginx
sudo certbot --nginx -d api.example.com
sudo certbot renew --dry-run
```

Each app must listen on `127.0.0.1` and its own port, and trust the proxy so it sees the real visitor IP. In Express:

```js
const port = process.env.PORT || 3001;
app.set('trust proxy', 1);
app.listen(port, '127.0.0.1');
```

## Deploy an update

```bash
cd ~/apps/shop-api
git pull
npm ci --omit=dev
pm2 reload shop-api      # restarts only this app
```

Take a snapshot before big changes.

## Add the next app

Add an entry to `ecosystem.config.js` with a new port, add an Nginx site and a certificate for its domain, then:

```bash
pm2 start ecosystem.config.js --only new-app
pm2 save
```

## How many apps fit?

There's no fixed number. It depends on traffic and on how much memory and CPU each app uses. Measure with `pm2 monit` (per app) and `free -h` (whole server). When RAM stays above about 80% at busy times, move up a plan.

## Checklist

- [ ] Node.js LTS installed
- [ ] Each app in its own folder, on its own port, listening on 127.0.0.1
- [ ] All apps in `ecosystem.config.js` with a memory limit
- [ ] `pm2 startup` and `pm2 save` done, pm2-logrotate installed
- [ ] Only ports 80 and 443 open in the firewall
- [ ] One Nginx site per domain, `nginx -t` passes
- [ ] SSL on every domain, `certbot renew --dry-run` passes

## Common errors

| Error | Fix |
|---|---|
| 502 Bad Gateway | The app isn't running or listens on a different port. Check `pm2 list`, `pm2 logs app-name` and the port in `proxy_pass`. |
| A domain shows the wrong app | A typo in `server_name`, or the site isn't linked in `sites-enabled`. Fix it, run `sudo nginx -t` and reload. |
| Certbot can't get a certificate | The domain doesn't point to this server yet, or port 80 is closed. Check with `dig +short api.example.com` and your firewall. |
| Apps are gone after a reboot | `pm2 startup` or `pm2 save` was skipped. Start the apps, then run both again. |
| WebSockets don't connect | The `Upgrade` and `Connection` lines are missing from that site's Nginx file. |
| Logs show every visitor as 127.0.0.1 | Add `app.set('trust proxy', 1)` in Express, or read the `X-Forwarded-For` header. |

Need a server? A [Volyte Linux VPS](https://volyte.com/linux-vps) runs on NVMe storage in Mumbai, Europe or the US, handed over hardened with a firewall set up, with DDoS protection and the same price at renewal.
