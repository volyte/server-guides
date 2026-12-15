# Secure a cPanel & WHM server (9 hardening steps)

Nine settings that close the usual gaps on a cPanel server: updates, brute-force protection, two-factor login, a firewall, a web application firewall, unused services, client accounts, SSL on the logins and backups. Almost all of them are built into WHM. Full guide with every step explained: **[How to Secure a cPanel & WHM Server: 9 Hardening Steps](https://volyte.com/blog/harden-cpanel-whm-server)**

## What you need

- A VPS with cPanel & WHM and root access.
- Your own public IP address, to whitelist before turning on cPHulk or the firewall.

## Files

| File | What it is |
|---|---|
| [`cpanel-security-check.sh`](cpanel-security-check.sh) | Read-only check that changes nothing: cPanel version and update tier, cPHulk, CSF and lfd (and whether CSF is still in TESTING mode), ModSecurity, SSH password login and port, backups, last boot and pending OS updates |

## Run the check

```bash
curl -O https://raw.githubusercontent.com/volyte/server-guides/main/linux/cpanel-hardening/cpanel-security-check.sh
sudo bash cpanel-security-check.sh
```

Lines marked `[OK]` are fine. Lines marked `[CHECK]` point to a step in the checklist below.

## The 9 steps

| # | Step | Where |
|---|---|---|
| 1 | Keep cPanel & WHM updated on RELEASE or STABLE (avoid EDGE on a live server) | WHM » Server Configuration » Update Preferences |
| 2 | Whitelist your own IP, then turn on cPHulk | WHM » Security Center » cPHulk Brute Force Protection |
| 3 | Turn on the two-factor policy; each user then adds an authenticator app | WHM » Security Center » Two-Factor Authentication |
| 4 | Run a firewall: CSF with lfd, now maintained by cPanel (set `TESTING = "0"` once it works) | WHM » Plugins » ConfigServer Security & Firewall |
| 5 | Install the OWASP ModSecurity Core Rule Set | WHM » Security Center » ModSecurity® Vendors |
| 6 | Switch off services you don't use; add an SSH key, then turn off SSH password login (in that order, to avoid a lockout) | WHM » Service Configuration » Service Manager · WHM » Security Center » Manage root's SSH Keys, then SSH Password Authorization Tweak |
| 7 | Strong passwords and one cPanel account per client | WHM » Security Center » Password Strength Configuration |
| 8 | A valid SSL certificate on the WHM and cPanel logins | WHM » SSL/TLS » Manage AutoSSL (check in Service Configuration » Manage Service SSL Certificates) |
| 9 | Backups stored off the server (a remote destination) | WHM » Backup » Backup Configuration |

Then open **WHM » Security Center » Security Advisor** for anything left.

## Checklist

- [ ] Update tier is RELEASE or STABLE, and automatic updates are on
- [ ] Your own IP is whitelisted, then cPHulk is on
- [ ] Two-factor login is on for root and resellers
- [ ] CSF and lfd are running, with TESTING mode off
- [ ] ModSecurity is on with the OWASP Core Rule Set
- [ ] Unused services are off; SSH password login is off
- [ ] Every client has their own cPanel account and a strong password
- [ ] The WHM and cPanel logins show a valid certificate
- [ ] Backups go to a remote destination, and one restore has been tested
- [ ] `cpanel-security-check.sh` shows no `[CHECK]` lines you didn't expect

## Common errors

| Error | Fix |
|---|---|
| Locked out after turning on cPHulk or CSF | Log in from the server console, then whitelist your IP: `csf -a 203.0.113.10` (use your own IP) and `csf -r`. In cPHulk, add it under Whitelist Management. |
| CSF blocks you every few minutes | lfd is counting failed logins from your IP. Whitelist it with `csf -a`, then check `/var/log/lfd.log`. |
| A site shows 403 after ModSecurity | A rule matched a normal request. Find the rule ID in WHM » Security Center » ModSecurity® Tools and turn that rule off for the site, not the whole rule set. |
| The check says CSF is in TESTING mode | Set `TESTING = "0"` in `/etc/csf/csf.conf`, then `csf -r`. |

Related: [first security steps on a new Linux VPS](../secure-new-vps) · [cPanel vs Plesk](https://volyte.com/blog/cpanel-vs-plesk).

A [Volyte cPanel VPS](https://volyte.com/cpanel-vps) runs on NVMe storage in Mumbai, Europe or the US, handed over hardened with a firewall already set up, with the same price at renewal.
