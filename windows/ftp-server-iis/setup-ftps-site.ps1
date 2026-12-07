#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Sets up a secure FTP (FTPS) site on IIS for one website folder, on Windows Server 2019, 2022 or 2025.

.DESCRIPTION
  Full guide: https://volyte.com/blog/ftp-server-windows-vps-iis
  The guide's steps 1-5 in one script:
    1. Installs the IIS FTP Server role
    2. Creates a local user just for FTP (asks for its password) with Modify rights on the website folder only
    3. Sets the passive port range (default 50000-50100)
    4. Opens port 21 and the passive range in Windows Firewall (optionally only for your team's IPs)
    5. Adds the FTP site: Require SSL with your website's certificate, Basic authentication only,
       Read + Write for the FTP user, and the server's public IP for passive connections
  It is safe to run again: anything that already exists is left alone.

  Your website and its certificate must already exist (see ../iis-website). The script looks for a
  certificate for -Domain in the WebHosting and My stores, where win-acme and IIS keep them.

.EXAMPLE
  .\setup-ftps-site.ps1 -Domain example.com -ExternalIp 203.0.113.25
  .\setup-ftps-site.ps1 -Domain example.com -ExternalIp 203.0.113.25 -FtpUser ftp-designer -AllowedIps 203.0.113.10,203.0.113.11
#>
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^(?!www\.)([a-z0-9-]+\.)+[a-z]{2,}$')]
    [string]$Domain,

    # The server's public IPv4 address, sent to FTP clients for passive connections
    [Parameter(Mandatory = $true)]
    [ipaddress]$ExternalIp,

    [ValidatePattern('^[A-Za-z0-9._-]{1,20}$')]
    [string]$FtpUser = 'ftp-designer',

    [string]$SitePath,

    [ValidateRange(1024, 65535)]
    [int]$PassiveLow = 50000,

    [ValidateRange(1024, 65535)]
    [int]$PassiveHigh = 50100,

    # Optional: only these IPs may connect (your team's fixed IPs)
    [string[]]$AllowedIps
)

$ErrorActionPreference = 'Stop'
$Domain = $Domain.ToLower()
if (-not $SitePath) { $SitePath = "C:\inetpub\sites\$Domain" }
$FtpSiteName = "$Domain FTP"
if ($PassiveHigh -le $PassiveLow) { throw "PassiveHigh must be bigger than PassiveLow." }
if (-not (Test-Path $SitePath)) { throw "Website folder $SitePath not found. Set up the website first, or pass -SitePath." }

function Write-Step($Text) { Write-Host "`n==> $Text" -ForegroundColor Yellow }

Write-Step "Finding the certificate for $Domain"
$cert = $null
$certStore = $null
foreach ($store in 'WebHosting', 'My') {
    $path = "Cert:\LocalMachine\$store"
    if (-not (Test-Path $path)) { continue }
    $found = Get-ChildItem $path |
        Where-Object { $_.NotAfter -gt (Get-Date) -and ($_.DnsNameList.Unicode -contains $Domain -or $_.Subject -eq "CN=$Domain") } |
        Sort-Object NotAfter -Descending | Select-Object -First 1
    if ($found) { $cert = $found; $certStore = $store; break }
}
if (-not $cert) {
    throw "No valid certificate for $Domain found. Get one with win-acme first (guide: host-website-windows-vps-iis, step 6)."
}
Write-Host "Using certificate $($cert.Thumbprint) from the $certStore store, valid until $($cert.NotAfter.ToString('d MMM yyyy'))."

Write-Step "1/5 Installing the FTP Server role"
Install-WindowsFeature -Name Web-Ftp-Server -IncludeAllSubFeature -IncludeManagementTools | Out-Null
Import-Module WebAdministration
Write-Host "FTP Server installed."

Write-Step "2/5 FTP user '$FtpUser'"
if (Get-LocalUser -Name $FtpUser -ErrorAction SilentlyContinue) {
    Write-Host "User $FtpUser already exists, keeping it."
} else {
    $pw = Read-Host -AsSecureString "Password for the FTP user (long and unique)"
    New-LocalUser -Name $FtpUser -Password $pw -PasswordNeverExpires -UserMayNotChangePassword | Out-Null
    Write-Host "User $FtpUser created (not an administrator)."
}
icacls $SitePath /grant "${FtpUser}:(OI)(CI)M" | Out-Null
Write-Host "$FtpUser can change files in $SitePath only."

Write-Step "3/5 Passive port range $PassiveLow-$PassiveHigh"
Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Filter 'system.ftpServer/firewallSupport' -Name 'lowDataChannelPort' -Value $PassiveLow
Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Filter 'system.ftpServer/firewallSupport' -Name 'highDataChannelPort' -Value $PassiveHigh

Write-Step "4/5 Firewall rules"
$rules = @(
    @{ Name = 'FTP control (21)'; Ports = '21' },
    @{ Name = "FTP passive ($PassiveLow-$PassiveHigh)"; Ports = "$PassiveLow-$PassiveHigh" }
)
foreach ($r in $rules) {
    if (Get-NetFirewallRule -DisplayName $r.Name -ErrorAction SilentlyContinue) {
        Write-Host "Rule '$($r.Name)' already exists, keeping it."
        continue
    }
    $ruleArgs = @{ DisplayName = $r.Name; Direction = 'Inbound'; Protocol = 'TCP'; LocalPort = $r.Ports; Action = 'Allow' }
    if ($AllowedIps) { $ruleArgs.RemoteAddress = $AllowedIps }
    New-NetFirewallRule @ruleArgs | Out-Null
    Write-Host "Rule '$($r.Name)' added."
}

Write-Step "5/5 FTP site '$FtpSiteName'"
if (Get-Website -Name $FtpSiteName) {
    Write-Host "FTP site already exists, updating its settings."
} else {
    New-WebFtpSite -Name $FtpSiteName -Port 21 -PhysicalPath $SitePath | Out-Null
    Write-Host "FTP site added on port 21."
}
$site = "IIS:\Sites\$FtpSiteName"
# Require SSL for logins and for file transfers, with the website's certificate
Set-ItemProperty $site -Name ftpServer.security.ssl.serverCertHash -Value $cert.Thumbprint
Set-ItemProperty $site -Name ftpServer.security.ssl.serverCertStoreName -Value $certStore
Set-ItemProperty $site -Name ftpServer.security.ssl.controlChannelPolicy -Value 'SslRequire'
Set-ItemProperty $site -Name ftpServer.security.ssl.dataChannelPolicy -Value 'SslRequire'
# Basic authentication only (no anonymous logins)
Set-ItemProperty $site -Name ftpServer.security.authentication.anonymousAuthentication.enabled -Value $false
Set-ItemProperty $site -Name ftpServer.security.authentication.basicAuthentication.enabled -Value $true
# Public IP for passive connections
Set-ItemProperty $site -Name ftpServer.firewallSupport.externalIp4Address -Value $ExternalIp.IPAddressToString
# Read + Write for the FTP user only
$existing = Get-WebConfiguration -PSPath 'IIS:\' -Location $FtpSiteName -Filter 'system.ftpServer/security/authorization/add' |
    Where-Object { $_.users -eq $FtpUser }
if (-not $existing) {
    Add-WebConfiguration -PSPath 'IIS:\' -Location $FtpSiteName -Filter 'system.ftpServer/security/authorization' `
        -Value @{ accessType = 'Allow'; users = $FtpUser; permissions = 'Read,Write' }
}

Restart-Service ftpsvc
Write-Host "FTP service restarted."

Write-Host "`nDone. Connect with FileZilla (guide step 6):" -ForegroundColor Green
Write-Host "  Host: $Domain (the name on the certificate, not the IP)   Port: 21"
Write-Host "  Encryption: Require explicit FTP over TLS   User: $FtpUser"
Write-Host "Guide: https://volyte.com/blog/ftp-server-windows-vps-iis"
