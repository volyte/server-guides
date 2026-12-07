# Secure FTP server on Windows Server (IIS + FTPS)

A separate FTP login that reaches only one website folder, with the connection encrypted with TLS. One PowerShell script does the whole setup. Full guide, including the IIS Manager steps if you'd rather click: **[How to Set Up a Secure FTP Server on a Windows VPS (IIS + FTPS)](https://volyte.com/blog/ftp-server-windows-vps-iis)**

Works on Windows Server 2019, 2022 and 2025. Your website and its free SSL certificate must already be set up ([`../iis-website`](../iis-website)).

## Run it

Take a snapshot first. Then open **Terminal (Admin)** and run:

```powershell
Invoke-WebRequest https://raw.githubusercontent.com/volyte/server-guides/main/windows/ftp-server-iis/setup-ftps-site.ps1 -OutFile setup-ftps-site.ps1
notepad setup-ftps-site.ps1     # read it first
Set-ExecutionPolicy -Scope Process Bypass
.\setup-ftps-site.ps1 -Domain example.com -ExternalIp 203.0.113.25
```

- `-ExternalIp` is your server's public IP. FTP clients need it for passive connections.
- Add `-AllowedIps 203.0.113.10,203.0.113.11` to let only your team's IPs connect.
- Add `-FtpUser name` to change the login name (default `ftp-designer`).
- The script asks for the FTP user's password without showing it.

## Connect with FileZilla

| Setting | Value |
|---|---|
| Protocol | FTP - File Transfer Protocol |
| Host | `example.com`, the name on the certificate, not the IP |
| Port | 21 |
| Encryption | Require explicit FTP over TLS |
| Logon type | Normal, with `ftp-designer` and its password |

## Checklist

- [ ] FTP Server role installed, `ftpsvc` running
- [ ] A separate FTP user, with Modify rights on the website folder only
- [ ] Passive range 50000-50100 set, service restarted
- [ ] Firewall rules for 21 and the passive range (limited to your team's IPs if you can)
- [ ] FTP site with Require SSL, Basic authentication and the external IP set
- [ ] Test upload with FileZilla over explicit TLS

## Common errors

| Error | Fix |
|---|---|
| 530 User cannot log in | Check that Basic authentication is on and the user is in the site's FTP Authorization Rules. |
| 534 Policy requires SSL | In FileZilla, set Encryption to "Require explicit FTP over TLS". |
| Logs in, then "Failed to retrieve directory listing" | The passive ports are blocked or the external IP is missing. Check the range, the firewall rule and the external IP, then `Restart-Service ftpsvc`. |
| 550 Access is denied when uploading | Run the `icacls` line again and check that Write is allowed in the authorization rule. |
| Certificate warning | Connect with the domain name that's on the certificate, not the IP. |

Never use plain FTP without TLS: anyone on the network path can read the password.

Need a server? A [Volyte Windows VPS](https://volyte.com/windows-vps) includes the Windows licence, with NVMe storage in Mumbai, Europe or the US.
