# Host a website on Windows Server with IIS

One PowerShell script installs IIS, creates your site folder, adds the website with both bindings (with and without www) and opens the firewall. Full guide with SSL, uploads and error fixes: **[How to Host a Website on Windows VPS with IIS (Free SSL)](https://volyte.com/blog/host-website-windows-vps-iis)**

Works on Windows Server 2019, 2022 and 2025.

## Run it

Open **Terminal (Admin)** (right-click the Start button), then:

```powershell
Invoke-WebRequest https://raw.githubusercontent.com/volyte/server-guides/main/windows/iis-website/setup-iis-site.ps1 -OutFile setup-iis-site.ps1
notepad setup-iis-site.ps1     # read it first
Set-ExecutionPolicy -Scope Process Bypass
.\setup-iis-site.ps1 -Domain example.com            # add -AspNet for ASP.NET 4.x sites
```

Then:

1. Point A records for `@` and `www` to the server's IP.
2. Get a free SSL certificate with [win-acme](https://www.win-acme.com/). Extract it to a permanent folder such as `C:\tools\win-acme`, run `wacs.exe` as Administrator and choose **N**.
3. Install IIS URL Rewrite, then copy [`web.config`](web.config) into your site folder to send every visitor to HTTPS.
4. Upload your website and delete the test `index.html`.

## Checklist

- [ ] Snapshot taken
- [ ] IIS installed (plus ASP.NET if your site needs it)
- [ ] Site folder created, IIS_IUSRS can read it
- [ ] Website added with bindings for example.com and www
- [ ] Ports 80 and 443 open, and nothing else for the website
- [ ] A records for @ and www point to the server
- [ ] Free SSL from win-acme, with its renewal task in Task Scheduler
- [ ] HTTP redirects to HTTPS
- [ ] Real files uploaded, test page removed

## Common errors

| Error | Fix |
|---|---|
| Bad Request – Invalid Hostname (400) | No binding matches the domain. Add the missing one, often www. |
| Blue IIS welcome page instead of your site | The request went to Default Web Site. Check your binding, then `Stop-Website "Default Web Site"`. |
| 403.14 Forbidden | No home page. Add `index.html` or your app's start page. Don't turn on directory browsing. |
| 401.3 Unauthorized | IIS can't read the files. Run the `icacls` line from the script again. |
| 500.19 | `web.config` uses a module that isn't installed, usually URL Rewrite. |

Need a server? A [Volyte Windows VPS](https://volyte.com/windows-vps) includes the Windows licence, with NVMe storage in Mumbai, Europe or the US.
