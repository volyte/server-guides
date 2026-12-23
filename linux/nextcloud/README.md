# Nextcloud on a Storage VPS: your own private cloud drive

Files for the guide: [How to Set Up Nextcloud on a VPS: Your Own Private Google Drive](https://volyte.com/blog/nextcloud-storage-vps)

Install method: **Nextcloud All-in-One (AIO)**, the official Docker install from the Nextcloud project. It brings Nextcloud, PostgreSQL, Redis, free SSL, background jobs and encrypted backups together.

## What you need

- A VPS with Ubuntu 24.04 or 26.04 and at least 2 vCPU / 4 GB RAM (AIO asks for 2 GB RAM, a dual-core CPU and 40 GB of system storage once any optional part is on)
- A subdomain such as `cloud.example.com` with an A record pointing to the VPS
- Ports 80 and 443 free: no Nginx or Apache already running on them

## 1. Install Docker

Use Docker's own packages, not the snap: https://docs.docker.com/engine/install/ubuntu/

## 2. Open only the web ports

Use one firewall only. If the server already runs CSF, don't enable UFW: check that 80 and 443 are in `TCP_IN` in `/etc/csf/csf.conf`. If you changed the file, run `sudo csf -r` and then `sudo systemctl restart docker`, because a CSF reload can clear Docker's own firewall rules. Then skip to step 3.

With UFW:

```bash
sudo ufw status
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
```

**Only if UFW is inactive and you don't use CSF:** allow the port you really use for SSH before you turn UFW on, or you lock yourself out. Find it with `sudo ss -tlnp | grep ssh`, put it in place of `SSH_PORT`, and keep your current session open while you test a second login.

```bash
sudo ufw allow SSH_PORT/tcp && sudo ufw enable
```

Docker publishes ports past UFW, so a UFW rule alone does not hide the admin page. That is why `compose.yaml` binds it to `127.0.0.1`.

## 3. Start it

```bash
sudo mkdir -p /opt/nextcloud && cd /opt/nextcloud
# copy compose.yaml here
sudo docker compose up -d
sudo docker compose ps
```

## 4. Open the admin page through an SSH tunnel

On your own computer:

```bash
ssh -L 8080:127.0.0.1:8080 user@203.0.113.10
```

Add `-p` and your port number if SSH doesn't use port 22.

Keep it open and visit `https://127.0.0.1:8080`. The certificate warning is expected here (it is self-signed). Save the passphrase it shows and log in with it. Then enter `cloud.example.com`, choose the optional parts you need and start the containers. Leave out what you don't use: ClamAV and full-text search need about 1 GB of extra RAM each, and Talk needs port 3478 open on TCP and UDP.

The page then shows the first admin login for `https://cloud.example.com`.

### Coming back to the admin page later

While Nextcloud is running, AIO blocks the direct passphrase login on port 8080. Open the tunnel again, log in to Nextcloud as admin, go to **Administration settings → Overview** and click the AIO button at the top. Then enter the AIO passphrase within 5 minutes. While the containers are stopped, the direct login always works.

## 5. Users, storage limits and safe share links

- **Accounts:** add users and groups, and set a quota for each person
- **Administration settings → Sharing:** enforce a password and an expiry date on public links
- **Two-factor login:** turn on the TOTP app, set it up on your own admin account first and save the backup codes. Then enforce it for everyone under Administration settings → Security
- **Sign-up:** there is no public sign-up by default; keep it that way

## 6. Phone and desktop

Install the Nextcloud apps from https://nextcloud.com/install/ and sign in with `https://cloud.example.com`.

## 7. Backups and updates

1. On a different server, install `borgbackup` and create a repository for these backups.
2. Open the AIO page (see "Coming back to the admin page later"). In the backup section, leave the local path blank and enter the remote repository address.
3. Press **Create backup**. The first try fails because the other server doesn't trust the key yet. Copy the public key AIO shows into `authorized_keys` there, then try again.

- One backup holds the files, database and configuration together, encrypted. **Keep the encryption password somewhere else**: without it the backup can't be restored.
- Turn on daily backups. You can let AIO update everything after each one.
- **Update by hand:** create a backup, press **Stop containers**, then **Start and update containers**.
- Test a restore on a spare server.

Files connected through the External storage app are not in this backup, so back them up separately.

A sync is not a backup: a file deleted on one device is deleted everywhere.

## Checklist

- [ ] `https://cloud.example.com` opens with a valid certificate
- [ ] `https://203.0.113.10:8080` does **not** open from outside
- [ ] Two-factor login is enforced
- [ ] Public links need a password and an expiry date
- [ ] A backup exists on another server, and a restore was tested

## Common problems

| Problem | Fix |
|---|---|
| Domain check fails | The A record must point to this VPS, and port 443 must be open and free |
| "port is already allocated" | Another web server uses port 80 or 443. Stop it, or follow the AIO [reverse proxy guide](https://github.com/nextcloud/all-in-one/blob/main/reverse-proxy.md) |
| Large upload stops in a third-party WebDAV app | Uploads without chunking are limited to 1 GB. Set `NEXTCLOUD_UPLOAD_LIMIT` in `compose.yaml`; the web page and official apps upload in chunks |
