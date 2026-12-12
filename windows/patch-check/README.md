# Windows Server patch check (read-only)

One PowerShell script that tells you, in a few seconds, whether a Windows server is up to date and whether it still needs a restart. Use it after every Microsoft security update, including emergency (out-of-band) ones. Latest example: **[Security News, 12 December 2026: Emergency IIS Patch and December Windows Server Updates](https://volyte.com/blog/iis-windows-security-december-2026)**

Works on Windows Server 2016, 2019, 2022 and 2025 (and Windows 10/11). PowerShell 5.1 or later.

**It changes nothing.** No installs, no restarts, no settings. It only reads. No KB numbers are hard-coded, so it works every month without edits.

## Run it

Open **Terminal (Admin)** or **PowerShell (Admin)** and run:

```powershell
Invoke-WebRequest https://raw.githubusercontent.com/volyte/server-guides/main/windows/patch-check/patch-check.ps1 -OutFile patch-check.ps1
notepad patch-check.ps1     # read it first
Set-ExecutionPolicy -Scope Process Bypass
.\patch-check.ps1
```

- Add `-Days 45` to change how long without an update counts as "behind" (default 35 days).
- Exit code `0` means up to date, `1` means install updates and restart, so you can use it in a scheduled task or monitoring check.

## What it shows

| Line | Where it comes from |
|---|---|
| Windows | The installed edition |
| Build | Build number plus the update revision (the part after the dot, for example `20348.xxxx`). The number after the dot goes up with each monthly update. |
| Last update | The newest successfully installed KB update and its date (Windows Update history, or `Get-HotFix` as a fallback). App and antivirus definition updates are left out. |
| Last boot | When the server last started |
| Restart pending | Whether Windows is waiting for a restart to finish installing updates |
| IIS (W3SVC) | Whether the IIS web server is installed, its version and whether it's running |
| .NET Framework | The installed .NET Framework 4.x version |

Then a one-line verdict:

- **Up to date:** no restart pending and an update installed within the last 35 days.
- **Install updates and restart:** a restart is pending, or no update has been installed in the last 35 days.

## If it says "Install updates and restart"

- [ ] Take a snapshot of the server first
- [ ] **Settings → Windows Update → Check for updates**, install everything offered (including .NET Framework updates)
- [ ] Restart the server. Security fixes only protect you after the restart.
- [ ] Run `.\patch-check.ps1` again and check the verdict and the build number

## Common questions

| Question | Answer |
|---|---|
| It says "Up to date", but Microsoft just released an emergency update | The script can't know about an update you haven't downloaded yet. Run **Check for updates** first, then this script. |
| "Last update: Unknown" | No update history was found. Run Windows Update and check again. |
| "Restart pending: YES" right after I restarted | Some updates need two restarts. Restart once more and run the script again. |
| Does it need admin rights? | It works without them on most servers, but run it as admin for the most complete update history. |

Need a server? A [Volyte Windows VPS](https://volyte.com/windows-vps) includes the Windows licence, with NVMe storage in Mumbai, Europe or the US.
