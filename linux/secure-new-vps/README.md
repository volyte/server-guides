# Secure a new Linux VPS

The first security steps for a new Ubuntu or Debian server, as one script. Full guide with every command explained, plus AlmaLinux/Rocky Linux steps: **[Secure Your Linux VPS in 10 Minutes: 8 First Steps](https://volyte.com/blog/secure-linux-vps)**

## Run it

Log in as root, then:

```bash
curl -fsSLO https://raw.githubusercontent.com/volyte/server-guides/main/linux/secure-new-vps/first-steps.sh
less first-steps.sh          # read it first
bash first-steps.sh deploy   # replace "deploy" with your own username
```

The script turns off root login and password login **only if your user has an SSH key**, so it can't lock you out by itself. Keep your first SSH window open until the new login works in a second window.

## Checklist

| Step | Done when… |
|---|---|
| Updates | `apt upgrade` shows nothing left to install |
| Own sudo user | `sudo whoami` prints `root` |
| SSH key | You log in without typing the server password |
| No root / password login | `ssh root@your-ip` is refused |
| Firewall | `ufw status` shows active, with only the ports you need |
| Fail2ban | `fail2ban-client status sshd` shows the jail running |
| Auto updates | `systemctl status unattended-upgrades` shows active |
| Snapshot + backups | A snapshot exists and backups are on |

## Locked out?

Your hosting provider can help through the server console. On a [Volyte VPS](https://volyte.com/linux-vps), our team helps 24/7 on chat or ticket.
