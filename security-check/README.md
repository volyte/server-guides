# 10-minute security check for Linux and Windows servers (read-only)

Two scripts that go through six checks on your server and show the result in one place. Full guide, with what a good result looks like and how to fix a bad one: **[Is Your Server Safe? A 10-Minute Security Check for Linux and Windows](https://volyte.com/blog/10-minute-server-security-check)**

**They don't change your settings.** They only read information. A script can't tell you whether a port or a user *belongs* on your server, so you still have to read the result.

## What's here

| File | For | Run it as |
|---|---|---|
| `linux-security-check.sh` | Ubuntu, Debian, AlmaLinux, Rocky Linux, RHEL | a user with `sudo` |
| `windows-security-check.ps1` | Windows Server | Administrator |

Testing so far: the Linux script passes `shellcheck` and a dry run, but has not been run on a real server. The Windows script was tried on a Windows 11 PC without administrator rights, and its login lists with sample data only. It has not been run on Windows Server. Read a script before you run it, as with any code from the internet.

## Linux

```bash
sudo apt update    # Ubuntu and Debian only, so the list of missing updates is current
sudo bash linux-security-check.sh /backups
```

## Windows

Open PowerShell as Administrator:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows-security-check.ps1 -Backups C:\Backups
```

Without administrator rights, Windows doesn't let you read its login records. That's why the script stops if you don't run it as Administrator. It lists successful logins from other addresses for the last 7 days, grouped by account and address.

In both commands, use your own backup folder at the end.

## The six checks

| Check | A good result |
|---|---|
| 1. Open ports | Only services you know and need |
| 2. Failed logins | Attempts are normal; every *successful* login is yours |
| 3. Users and administrators | You know every name. On Linux, only `root` has uid 0 |
| 4. Updates | Nothing important missing, no restart waiting |
| 5. Firewall | On. On Windows, all three profiles say `True` |
| 6. Last backup | From last night, with a copy away from the server (no script can check that part) |

Using Docker on Linux? Ports published by Docker bypass UFW, so bind them to `127.0.0.1`.

## If something looks strange

1. Ask your team first. An unknown account often belongs to an old developer or a program.
2. Take a snapshot and write down what you see: names, times and IP addresses.
3. Disable the account instead of deleting it, limit logins to your own IP address, and change passwords and SSH keys from a clean computer.
4. If someone really got in, set up a clean server and restore the data from a backup made before that.

A good result doesn't prove that a server is safe. The scripts don't test your website's code, its plugins or passwords used elsewhere. Repeat the check every month.

Need a server? [Linux VPS](https://volyte.com/linux-vps) and [Windows VPS](https://volyte.com/windows-vps) from Volyte are handed over already hardened, with a firewall set up, in Mumbai, Europe or the US.
