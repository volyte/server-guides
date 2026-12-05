# Point your domain to your VPS

A checklist for connecting a domain to a server, wherever the domain is registered, without breaking email. Full guide with fixes for every problem: **[How to Point Your Domain to Your VPS (DNS A Record + Free SSL)](https://volyte.com/blog/point-domain-to-vps)**

Examples below use `example.com` and the IP `203.0.113.25`. Replace them with your own.

## 1. Find where your DNS is managed

Look at the domain's nameservers at your registrar:

- The registrar's own nameservers → edit DNS at the registrar.
- `xxx.ns.cloudflare.com` → edit DNS in Cloudflare.

## 2. Add the A records

| Type | Name | Value | TTL |
|---|---|---|---|
| A | `@` | `203.0.113.25` | Auto or 1 hour |
| A | `www` | `203.0.113.25` | Auto or 1 hour |

- Instead of the `www` A record, a CNAME `www` → `example.com` also works.
- Delete old A and AAAA records for `@` and `www` that point somewhere else.
- **Don't touch the MX records.** They control your email. Changing A records moves only the website.

## 3. Check that DNS has updated

```bash
dig +short example.com @8.8.8.8        # Mac / Linux
nslookup example.com 8.8.8.8           # Windows
```

When it prints your server's IP, DNS is ready. It usually takes 5–60 minutes, sometimes a few hours.

## 4. Tell the web server about the domain

- **Nginx:** `server_name example.com www.example.com;` then `sudo nginx -t && sudo systemctl reload nginx`
- **Apache:** `ServerName example.com` and `ServerAlias www.example.com`, then `sudo systemctl reload apache2`
- **IIS:** add bindings for `example.com` and `www.example.com` on port 80 (or use [`setup-iis-site.ps1`](../../windows/iis-website))
- **cPanel / Plesk:** add the domain in the panel.

Ports 80 and 443 must be open in the firewall.

## 5. Add free SSL

- **Nginx:** `sudo apt install certbot python3-certbot-nginx` then `sudo certbot --nginx -d example.com -d www.example.com`
- **IIS:** [win-acme](https://www.win-acme.com/)
- **cPanel / Plesk:** AutoSSL or the Let's Encrypt extension

SSL works only after DNS points to the server.

## If it doesn't work

| What you see | What to do |
|---|---|
| The old website still shows | DNS hasn't updated for you yet. Check against 8.8.8.8, then clear the browser cache or try mobile data. |
| Sometimes the old site, sometimes the new one | There are two A (or AAAA) records for the same name. Delete the old one. |
| "This site can't be reached" | DNS is fine, but the server isn't answering. Check that the web server is running and ports 80/443 are open. |
| The server's default page appears | The web server doesn't know the domain yet. Repeat step 4. |
| Email stopped working | An MX record was changed or deleted. Put back the records from your email provider. |

Setting up email on the domain too? See [Business Email on Your Domain: MX, SPF, DKIM and DMARC, Step by Step](https://volyte.com/blog/business-email-spf-dkim-dmarc).
