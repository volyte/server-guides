# Private AI chatbot on a VPS (Ollama + Open WebUI)

Your own AI chat page for your team: Ollama runs open models (Llama, Qwen, Mistral) on the server, Open WebUI gives everyone a chat page with logins, and Nginx with a free certificate puts it on your own HTTPS address. The chats never leave your server. Full guide with every step explained: **[How to Run Your Own Private AI Chatbot on a VPS (Ollama + Open WebUI)](https://volyte.com/blog/private-ai-chatbot-ollama-vps)**

Written for Ubuntu 22.04 / 24.04, **CPU only (no GPU)**.

## Which model and how much RAM

4-bit models, as Ollama downloads them by default. RAM includes about 1 GB for Open WebUI plus the OS. Speeds are approximate and depend on the model, prompt length and how many people chat at once.

| Model size | Examples | RAM | Approx. speed | Volyte plan |
|---|---|---|---|---|
| 1–3B | `llama3.2:3b`, `qwen2.5:3b` | ~4 GB | ~8–15 words/sec | LVPS-1 (4 vCPU, 8 GB) |
| 7–8B (recommended) | `llama3.1:8b`, `qwen2.5:7b`, `mistral:7b` | ~8 GB | ~4–8 words/sec | LVPS-2 (6 vCPU, 12 GB) |
| 13–14B | `qwen2.5:14b`, `phi4` | ~14 GB | ~2–4 words/sec | LVPS-3 (8 vCPU, 24 GB) |
| Several users / 2 models | any | 24 GB+ | depends on load | LVPS-4 (12 vCPU, 48 GB) |

70B models are too slow on CPU. Models are 2–9 GB each on disk.

## What you need

- A Linux VPS sized from the table, and a user with sudo rights.
- A secured server ([first security steps](../../linux/secure-new-vps)).
- A subdomain such as `ai.example.com` with an A record pointing to the server ([how to point a domain to your VPS](https://volyte.com/blog/point-domain-to-vps)).
- Docker. If it isn't installed:

```bash
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER   # log out and back in
```

## Set it up

Take a snapshot first.

```bash
# 1. Ollama (listens on 127.0.0.1:11434 only; keep it that way)
curl -fsSL https://ollama.com/install.sh | sh
systemctl status ollama

# 2. Pull and test a model (pick one from the table)
ollama pull llama3.1:8b
ollama run llama3.1:8b "Write a two-line welcome message for a new customer."
ollama list

# 3. Open WebUI in Docker, on the host network, private on 127.0.0.1:8080
docker run -d --network=host \
  -v open-webui:/app/backend/data \
  -e OLLAMA_BASE_URL=http://127.0.0.1:11434 \
  -e HOST=127.0.0.1 -e PORT=8080 \
  --name open-webui --restart always \
  ghcr.io/open-webui/open-webui:main
docker logs -f open-webui

# 4. Firewall: only SSH, HTTP and HTTPS (never open 11434 or 8080)
sudo ufw allow OpenSSH
sudo ufw allow 80,443/tcp
sudo ufw enable
sudo ufw status

# 5. Nginx + free SSL, using nginx/ai.example.com.conf from this folder
sudo apt install -y nginx certbot python3-certbot-nginx
sudo nano /etc/nginx/sites-available/ai.example.com
sudo ln -s /etc/nginx/sites-available/ai.example.com /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
sudo certbot --nginx -d ai.example.com
```

If SSH runs on another port, allow that port (`sudo ufw allow <port>/tcp`) before `sudo ufw enable`, or you can lock yourself out. If your server uses CSF instead of UFW, make sure `TCP_IN` allows only your SSH port, 80 and 443 for this.

## 6. Create the admin account

Open `https://ai.example.com`. The first account becomes the admin. Then go to **Admin Panel → Settings → General** and turn off **Enable New Sign Ups**. Add team members under **Admin Panel → Users**.

## 7. Update

Take a snapshot first.

```bash
docker pull ghcr.io/open-webui/open-webui:main
docker stop open-webui && docker rm open-webui
# run the docker run command from step 3 again
curl -fsSL https://ollama.com/install.sh | sh   # updates Ollama
ollama pull llama3.1:8b                          # refresh a model
```

Your users, chats and settings are kept in the `open-webui` volume.

## Checklist

- [ ] Ollama running, listening on 127.0.0.1 only (no `OLLAMA_HOST=0.0.0.0`)
- [ ] A model pulled that fits your RAM
- [ ] Open WebUI running on 127.0.0.1:8080
- [ ] Only your SSH port, 80 and 443 open in the firewall
- [ ] Nginx site enabled, `nginx -t` passes, certificate installed
- [ ] Admin account created, new sign-ups turned off

## Why Ollama must stay private

Ollama has no login of its own. If port 11434 is reachable from the internet, anyone can use your server's CPU for free. Keep it on 127.0.0.1 and let people in only through Open WebUI, behind HTTPS and its own accounts.

Need a server? A [Volyte Linux VPS](https://volyte.com/linux-vps) runs on NVMe storage in Mumbai, Europe or the US, handed over hardened with a firewall set up, with DDoS protection and the same price at renewal.
