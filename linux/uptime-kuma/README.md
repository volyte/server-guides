# Uptime Kuma: free website monitoring on your VPS

Know your site is down before your customers do. [Uptime Kuma](https://github.com/louislam/uptime-kuma) is a free, open-source monitor you run on your own server: it checks websites, ports and servers, alerts you by email or Telegram, warns before SSL certificates expire, and gives you a public status page. Full guide with every step explained: **[How to Monitor Your Websites for Free with Uptime Kuma on a VPS](https://volyte.com/blog/uptime-kuma-website-monitoring-vps)**

Written for Ubuntu 22.04 / 24.04 with Uptime Kuma 2.x (the `louislam/uptime-kuma:2` image).

## What you need

- A Linux VPS. Uptime Kuma is light: it runs fine next to your websites on a 4 vCPU / 8 GB server.
- A secured server ([first security steps](../secure-new-vps)) and a user with sudo rights.
- A subdomain such as `status.example.com` with an A record pointing to the server. Uptime Kuma does **not** work in a subfolder like `example.com/status`.
- Docker. If it isn't installed:

```bash
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER   # log out and back in
```

## Set it up

Take a snapshot first.

```bash
# 1. Uptime Kuma in Docker, private on 127.0.0.1:3001 (compose.yaml from this folder)
mkdir -p ~/uptime-kuma && cd ~/uptime-kuma
nano compose.yaml
docker compose up -d
docker compose ps                # STATUS should say Up

# 2. Firewall: only SSH, HTTP and HTTPS (never open 3001)
sudo ufw allow OpenSSH
sudo ufw allow 80,443/tcp
sudo ufw enable
sudo ufw status

# 3. Nginx + free SSL, using nginx/status.example.com.conf from this folder
sudo apt install -y nginx certbot python3-certbot-nginx
sudo nano /etc/nginx/sites-available/status.example.com
sudo ln -s /etc/nginx/sites-available/status.example.com /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
sudo certbot --nginx -d status.example.com
```

If SSH runs on another port, allow that port (`sudo ufw allow <port>/tcp`) before `sudo ufw enable`, or you can lock yourself out. If your server uses CSF instead of UFW, make sure 80 and 443 are in `TCP_IN` and 3001 is not.

Already hosting sites with Nginx? Just add this as one more server block: see [`nginx-multiple-sites`](../nginx-multiple-sites).

## 4. Claim the dashboard right away

Open `https://status.example.com` **straight after step 3**. The first person to open it creates the admin account, so don't leave it unclaimed. Then:

- **Settings → Security:** turn on two-factor authentication (2FA).
- **Settings → Reverse Proxy:** set **Trust Proxy** to **Yes**, so the logs show real visitor IPs.

## 5. Add monitors and alerts

- **Settings → Notifications → Setup Notification:** add **Telegram** (bot token + chat ID) or **Email (SMTP)**, and send a test.
- **Add New Monitor:**
  - **HTTP(s)** for each website. Under advanced options, tick **Certificate Expiry Notification** to be warned before SSL runs out.
  - **TCP Port** for a service such as a database or mail server.
  - **Ping** for a server.
  - Set the interval (60 seconds is a good default; it can go down to 20).
- **Status Pages → New Status Page:** pick the monitors to show your customers, and share the link.

## 6. Update

Take a snapshot first.

```bash
cd ~/uptime-kuma
docker compose pull
docker compose up -d
```

Your monitors and settings are kept in `~/uptime-kuma/data`.

## Checklist

- [ ] Uptime Kuma running, port 3001 published on 127.0.0.1 only
- [ ] Only your SSH port, 80 and 443 open in the firewall
- [ ] Nginx site with the WebSocket headers, `nginx -t` passes, certificate installed
- [ ] Admin account created, 2FA on, Trust Proxy set
- [ ] A test alert received by Telegram or email
- [ ] HTTP(s) monitors with certificate expiry alerts for every site
- [ ] A second check from outside the server, so you also hear when the whole server goes down

## Errors

| What you see | Fix |
|---|---|
| Dashboard loads but stays empty or keeps reconnecting | The WebSocket headers (`Upgrade`, `Connection`) are missing from the Nginx site |
| `502 Bad Gateway` | The container isn't running: `docker compose ps`, then `docker compose logs` |
| Page works on `http://IP:3001` from outside | The port is published on all interfaces: use `127.0.0.1:3001:3001` in `compose.yaml` and run `docker compose up -d` again |
| Blank page at `example.com/status` | Subfolders aren't supported: use a subdomain |

## One limit to know

A monitor on the same server as your sites can't tell you when that whole server goes down. Run Uptime Kuma on a separate small VPS, or add one outside check (for example from a second server) that watches the Uptime Kuma page itself.

Need a server? A [Volyte Linux VPS](https://volyte.com/linux-vps) runs on NVMe storage in Mumbai, Europe or the US, handed over hardened with a firewall set up, with DDoS protection and the same price at renewal.
