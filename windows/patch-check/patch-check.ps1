<#
.SYNOPSIS
  Read-only Windows Server patch check by Volyte.

.DESCRIPTION
  Shows the Windows version and build, the last installed update and its date,
  the last boot time, whether a restart is pending, whether IIS is installed and
  the .NET Framework version. Ends with a one-line verdict.

  It changes nothing: no installs, no restarts, no settings. Safe to run any time.
  No KB numbers are hard-coded, so it works every month without edits.

  Exit code: 0 = up to date, 1 = install updates and restart.

.PARAMETER Days
  How many days without a new update counts as "behind". Default 35
  (Microsoft releases updates on the second Tuesday of every month).

.EXAMPLE
  .\patch-check.ps1
  .\patch-check.ps1 -Days 45

.LINK
  https://github.com/volyte/server-guides/tree/main/windows/patch-check
#>
[CmdletBinding()]
param(
    [ValidateRange(1, 365)]
    [int]$Days = 35
)

$ErrorActionPreference = 'Stop'

function Get-RegValue([string]$Path, [string]$Name) {
    try { (Get-ItemProperty -Path $Path -Name $Name -ErrorAction Stop).$Name } catch { $null }
}

# --- Windows version and build ---------------------------------------------
$cv      = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$os      = Get-CimInstance Win32_OperatingSystem
$build   = Get-RegValue $cv 'CurrentBuildNumber'
$ubr     = Get-RegValue $cv 'UBR'
$display = Get-RegValue $cv 'DisplayVersion'
$buildText = if ($null -ne $ubr) { "$build.$ubr" } else { "$build" }
if ($display) { $buildText += " ($display)" }

# --- Last installed update -------------------------------------------------
# 1) Windows Update history (read-only query; KB updates only, not app or
#    antivirus updates), 2) Get-HotFix as a fallback.
$lastTitle = $null
$lastDate  = $null
try {
    $searcher = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher()
    $count = $searcher.GetTotalHistoryCount()
    if ($count -gt 0) {
        $entry = $searcher.QueryHistory(0, [Math]::Min($count, 200)) |
            Where-Object { $_.Operation -eq 1 -and $_.ResultCode -in 2, 3 -and $_.Title -match 'KB\d+' -and $_.Title -notmatch 'Defender|Security Intelligence|Malicious Software Removal' } |
            Sort-Object Date -Descending | Select-Object -First 1
        if ($entry) { $lastTitle = $entry.Title; $lastDate = $entry.Date.ToLocalTime() }
    }
} catch { }

if (-not $lastDate) {
    $hf = Get-HotFix -ErrorAction SilentlyContinue | Where-Object { $_.InstalledOn } |
        Sort-Object InstalledOn -Descending | Select-Object -First 1
    if ($hf) { $lastTitle = "$($hf.HotFixID) ($($hf.Description))"; $lastDate = [datetime]$hf.InstalledOn }
}

# --- Last boot ------------------------------------------------------------
$lastBoot = $os.LastBootUpTime

# --- Restart pending? -----------------------------------------------------
$pendingReasons = @()
if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') {
    $pendingReasons += 'Windows servicing'
}
if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') {
    $pendingReasons += 'Windows Update'
}
try {
    if ((New-Object -ComObject Microsoft.Update.SystemInfo).RebootRequired -and ($pendingReasons -notcontains 'Windows Update')) {
        $pendingReasons += 'Windows Update'
    }
} catch { }
$rebootPending = $pendingReasons.Count -gt 0

# --- IIS --------------------------------------------------------------------
$w3svc = Get-Service -Name W3SVC -ErrorAction SilentlyContinue
if ($w3svc) {
    $iisMajor = Get-RegValue 'HKLM:\SOFTWARE\Microsoft\InetStp' 'MajorVersion'
    $iisMinor = Get-RegValue 'HKLM:\SOFTWARE\Microsoft\InetStp' 'MinorVersion'
    $iisText = "Installed"
    if ($iisMajor) { $iisText += " (IIS $iisMajor.$iisMinor)" }
    $iisText += ", service $($w3svc.Status)"
} else {
    $iisText = 'Not installed'
}

# --- .NET Framework 4.x -----------------------------------------------------
$release = Get-RegValue 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' 'Release'
$netText = switch ($release) {
    { $null -eq $_ }   { 'Not found'; break }
    { $_ -ge 533320 }  { '4.8.1'; break }
    { $_ -ge 528040 }  { '4.8'; break }
    { $_ -ge 461808 }  { '4.7.2'; break }
    { $_ -ge 461308 }  { '4.7.1'; break }
    { $_ -ge 460798 }  { '4.7'; break }
    default            { 'Older than 4.7' }
}
if ($release) { $netText += " (release $release)" }

# --- Report -----------------------------------------------------------------
$fmt = 'dd MMM yyyy HH:mm'
$age = if ($lastDate) { [int][Math]::Floor(((Get-Date) - $lastDate).TotalDays) } else { $null }

Write-Host ''
Write-Host 'Volyte patch check (read-only)' -ForegroundColor Cyan
Write-Host '------------------------------'
'{0,-22} {1}' -f 'Windows', $os.Caption.Trim()          | Write-Host
'{0,-22} {1}' -f 'Build', $buildText                    | Write-Host
if ($lastDate) {
    '{0,-22} {1} ({2} day{3} ago)' -f 'Last update', $lastDate.ToString($fmt), $age, $(if ($age -eq 1) { '' } else { 's' }) | Write-Host
    '{0,-22} {1}' -f '', $lastTitle                     | Write-Host
} else {
    '{0,-22} {1}' -f 'Last update', 'Unknown (no update history found)' | Write-Host
}
'{0,-22} {1}' -f 'Last boot', $lastBoot.ToString($fmt)  | Write-Host
'{0,-22} {1}' -f 'Restart pending', $(if ($rebootPending) { 'YES (' + ($pendingReasons -join ', ') + ')' } else { 'No' }) | Write-Host
'{0,-22} {1}' -f 'IIS (W3SVC)', $iisText                | Write-Host
'{0,-22} {1}' -f '.NET Framework', $netText             | Write-Host
Write-Host ''

# --- Verdict ----------------------------------------------------------------
$behind = (-not $lastDate) -or ($age -gt $Days)
if ($rebootPending -or $behind) {
    $why = @()
    if ($rebootPending) { $why += 'a restart is pending' }
    if (-not $lastDate) { $why += 'no update history found' }
    elseif ($behind)    { $why += "no update in the last $Days days" }
    Write-Host ("Verdict: Install updates and restart (" + ($why -join '; ') + ').') -ForegroundColor Yellow
    Write-Host 'Take a snapshot first, then Settings > Windows Update > Check for updates, install everything, restart, and run this again.'
    exit 1
} else {
    Write-Host 'Verdict: Up to date (no restart pending, last update within ' -NoNewline -ForegroundColor Green
    Write-Host "$Days days)." -ForegroundColor Green
    Write-Host 'Still check Windows Update after each emergency (out-of-band) update from Microsoft.'
    exit 0
}
