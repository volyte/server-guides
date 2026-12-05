#!/usr/bin/env bash
# first-steps.sh: first security steps for a new Ubuntu or Debian VPS.
# Full guide (with AlmaLinux/Rocky steps): https://volyte.com/blog/secure-linux-vps
#
# Usage, logged in as root:
#   bash first-steps.sh deploy        # "deploy" = the name of your own user
#
# What it does:
#   1. Installs all updates
#   2. Creates your own user with sudo (asks you for its password)
#   3. Copies root's SSH key to that user, if root has one
#   4. Turns on the firewall (SSH, HTTP and HTTPS only)
#   5. Installs Fail2ban to block repeated login attempts
#   6. Turns on automatic security updates
#   7. Turns off root login and password login, but ONLY if your user has an SSH key
#
# Keep this SSH window open until you have tested the new login in a second window.

set -euo pipefail

NEW_USER="${1:-}"

say()  { printf '\n\033[1;33m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;31m!!  %s\033[0m\n' "$*"; }

if [[ -z "$NEW_USER" ]]; then
  echo "Usage: bash $0 <your-username>"
  exit 1
fi
if [[ ! "$NEW_USER" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
  echo "Use a simple username: lowercase letters, numbers, - or _ (for example: deploy)."
  exit 1
fi
if [[ $EUID -ne 0 ]]; then
  echo "Run this as root."
  exit 1
fi

# shellcheck source=/dev/null
. /etc/os-release
if [[ "${ID:-}" != "ubuntu" && "${ID:-}" != "debian" ]]; then
  echo "This script is for Ubuntu and Debian. For AlmaLinux/Rocky, follow the guide:"
  echo "https://volyte.com/blog/secure-linux-vps"
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

say "1/7 Installing updates"
apt-get update
apt-get -y upgrade
apt-get -y install sudo ufw fail2ban unattended-upgrades

say "2/7 Creating user '$NEW_USER' with sudo"
if id "$NEW_USER" >/dev/null 2>&1; then
  echo "User $NEW_USER already exists, keeping it."
else
  adduser --gecos "" "$NEW_USER"
fi
usermod -aG sudo "$NEW_USER"

say "3/7 SSH key for '$NEW_USER'"
USER_HOME="$(getent passwd "$NEW_USER" | cut -d: -f6)"
USER_KEYS="$USER_HOME/.ssh/authorized_keys"
if [[ -s /root/.ssh/authorized_keys && ! -s "$USER_KEYS" ]]; then
  install -d -m 700 -o "$NEW_USER" -g "$NEW_USER" "$USER_HOME/.ssh"
  install -m 600 -o "$NEW_USER" -g "$NEW_USER" /root/.ssh/authorized_keys "$USER_KEYS"
  echo "Copied root's SSH key to $NEW_USER."
elif [[ -s "$USER_KEYS" ]]; then
  echo "$NEW_USER already has an SSH key."
else
  echo "No SSH key found yet. Add one from your own computer (see the guide, step 3), then run this script again."
fi

say "4/7 Firewall"
SSH_PORT="$(sshd -T 2>/dev/null | awk '/^port /{print $2; exit}')"
SSH_PORT="${SSH_PORT:-22}"
ufw allow "${SSH_PORT}/tcp"
ufw allow 80,443/tcp
ufw --force enable
ufw status

say "5/7 Fail2ban"
if [[ ! -f /etc/fail2ban/jail.local ]]; then
  # backend = systemd reads the journal, which works on both Ubuntu and Debian 12
  cat > /etc/fail2ban/jail.local <<'EOF'
[sshd]
enabled = true
backend = systemd
EOF
fi
systemctl enable --now fail2ban
systemctl restart fail2ban
sleep 2
fail2ban-client status sshd || warn "Fail2ban isn't running yet. Check: journalctl -u fail2ban"

say "6/7 Automatic security updates"
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
systemctl enable --now unattended-upgrades
echo "Security updates now install every day. Kernel updates still need a reboot."

say "7/7 Root login and password login"
if [[ -s "$USER_KEYS" ]]; then
  # Files in sshd_config.d are read first, and the first value wins,
  # so 00- beats files such as 50-cloud-init.conf.
  cat > /etc/ssh/sshd_config.d/00-first-steps.conf <<'EOF'
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
EOF
  if ! sshd -t; then
    rm -f /etc/ssh/sshd_config.d/00-first-steps.conf
    warn "SSH settings test failed, so nothing was changed. Fix the error above and run again."
    exit 1
  fi
  systemctl reload ssh 2>/dev/null || systemctl restart ssh
  echo "Root login and password login are now OFF."
  warn "Keep THIS window open. In a NEW window, test: ssh ${NEW_USER}@<your-server-ip> -p ${SSH_PORT}"
  warn "If the new login fails, undo it here: rm /etc/ssh/sshd_config.d/00-first-steps.conf && systemctl reload ssh"
else
  warn "Skipped: $NEW_USER has no SSH key, so turning off passwords would lock you out."
  echo "Add a key (guide step 3), then run this script again to finish this step."
fi

say "Done. Services listening for connections:"
ss -tulpn
echo
echo "Last step: take a snapshot from your client area and turn on backups."
echo "Full guide: https://volyte.com/blog/secure-linux-vps"
