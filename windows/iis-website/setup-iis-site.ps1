#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Installs IIS and adds a website for your domain on Windows Server 2019, 2022 or 2025.

.DESCRIPTION
  Full guide: https://volyte.com/blog/host-website-windows-vps-iis
  Steps 1-4 of the guide in one script:
    1. Installs IIS (and ASP.NET 4.x with -AspNet)
    2. Creates C:\inetpub\sites\<domain> with a test page and read access for IIS
    3. Adds the website with bindings for <domain> and www.<domain>
    4. Opens ports 80 and 443 in Windows Firewall
  It is safe to run again: anything that already exists is left alone.

.EXAMPLE
  .\setup-iis-site.ps1 -Domain example.com
  .\setup-iis-site.ps1 -Domain example.com -AspNet
#>
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^(?!www\.)([a-z0-9-]+\.)+[a-z]{2,}$')]
    [string]$Domain,

    [switch]$AspNet
)

$ErrorActionPreference = 'Stop'
$Domain = $Domain.ToLower()
$SitePath = "C:\inetpub\sites\$Domain"

function Write-Step($Text) { Write-Host "`n==> $Text" -ForegroundColor Yellow }

Write-Step "1/4 Installing IIS"
Install-WindowsFeature -Name Web-Server -IncludeManagementTools | Out-Null
if ($AspNet) {
    Install-WindowsFeature -Name Web-Asp-Net45 | Out-Null
    Write-Host "ASP.NET 4.x installed."
}
Write-Host "IIS installed."

Write-Step "2/4 Creating the site folder $SitePath"
if (-not (Test-Path $SitePath)) {
    New-Item -ItemType Directory -Path $SitePath | Out-Null
}
if (-not (Get-ChildItem $SitePath -Force | Select-Object -First 1)) {
    Set-Content -Path "$SitePath\index.html" -Value "<h1>$Domain is working</h1>" -Encoding UTF8
    Write-Host "Added a test page. Delete it after you upload your real site."
}
icacls $SitePath /grant "IIS_IUSRS:(OI)(CI)RX" | Out-Null

Write-Step "3/4 Adding the website in IIS"
Import-Module WebAdministration
if (Get-Website -Name $Domain) {
    Write-Host "Site $Domain already exists, keeping it."
} else {
    New-Website -Name $Domain -PhysicalPath $SitePath -HostHeader $Domain -Port 80 | Out-Null
    Write-Host "Site $Domain added."
}
if (-not (Get-WebBinding -Name $Domain -HostHeader "www.$Domain" -Port 80)) {
    New-WebBinding -Name $Domain -HostHeader "www.$Domain" -Port 80 -Protocol http
    Write-Host "Binding www.$Domain added."
}

Write-Step "4/4 Opening ports 80 and 443"
if (-not (Get-NetFirewallRule -DisplayName "Web HTTP and HTTPS" -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -DisplayName "Web HTTP and HTTPS" -Direction Inbound -Protocol TCP -LocalPort 80,443 -Action Allow | Out-Null
}
Write-Host "Ports 80 and 443 are open."

Write-Host "`nDone. Next steps (guide steps 5-8):" -ForegroundColor Green
Write-Host "  - Point A records for @ and www to this server's IP."
Write-Host "  - Get free SSL with win-acme (win-acme.com): run wacs.exe as Administrator, choose N."
Write-Host "  - Install IIS URL Rewrite, then copy web.config from this folder to send visitors to HTTPS."
Write-Host "  - Upload your website to $SitePath and delete the test index.html."
Write-Host "Guide: https://volyte.com/blog/host-website-windows-vps-iis"
