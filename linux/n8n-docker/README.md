# Self-host n8n with Docker + free HTTPS

n8n in Docker, behind Caddy, which gets a free HTTPS certificate and renews it by itself. Full guide with every step explained: **[How to Install n8n on a VPS (Docker + Free HTTPS)](https://volyte.com/blog/install-n8n-on-vps)**

## What you need

- A Linux VPS with Ubuntu 24.04 or Debian 12. 2 GB RAM is enough to try n8n; for business workflows use 4 GB or more.
- A subdomain such as `n8n.example.com`, with an A record pointing to the server. ([How to point a domain to your VPS](https://volyte.com/blog/point-domain-to-vps))
- A secured server ([first security steps](../../linux/secure-new-vps)).

## Set it up

```bash
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER      # then log out and back in

sudo ufw allow 80,443/tcp

mkdir ~/n8n && cd ~/n8n
# copy docker-compose.yml, Caddyfile and backup.sh from this folder into ~/n8n
# replace n8n.example.com in docker-compose.yml (2 places) and in Caddyfile

docker compose up -d
docker compose logs -f caddy       # wait for "certificate obtained successfully"
```

Open `https://n8n.example.com` and **create the owner account straight away**. Until you do, anyone who finds the address can claim it.

## Update

Take a server snapshot first, then:

```bash
cd ~/n8n
docker compose pull
docker compose up -d
docker image prune -f
```

## Back up

```bash
bash backup.sh      # saves ~/backups/n8n-YYYY-MM-DD.tar.gz, keeps 14 days
```

## Common problems

| Problem | Usual fix |
|---|---|
| No certificate, browser shows an error | The subdomain doesn't point to the server yet, or port 80 is closed. Check `dig +short n8n.example.com`, `ufw status`, `docker compose logs caddy`. |
| Webhook URLs show `localhost:5678` | `WEBHOOK_URL` is missing or misspelled. Fix it and run `docker compose up -d`. |
| Times are off by 5½ hours | Set `GENERIC_TIMEZONE` and `TZ` to `Asia/Kolkata`. |
| n8n gets slow or restarts | The server is out of memory. Check with `free -h`. |

Rather skip the setup? Volyte's [n8n VPS](https://volyte.com/n8n-vps) comes with n8n pre-installed.
