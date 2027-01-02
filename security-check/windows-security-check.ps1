# 10-minute security check for a Windows server. Read-only: it changes nothing.
# Run in PowerShell as Administrator:
#   powershell -ExecutionPolicy Bypass -File .\windows-security-check.ps1 -Backups C:\Backups
#Requires -RunAsAdministrator
param([string]$Backups = 'C:\Backups')

'== 1. Ports open to the network'
Get-NetTCPConnection -State Listen |
  Where-Object { $_.LocalAddress -notin '127.0.0.1', '::1' } |
  Sort-Object LocalPort -Unique |
  Select-Object LocalPort, @{n='Program'; e={ (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName }} |
  Format-Table -AutoSize

'== 2. Failed logins in the last 24 hours'
try {
  $failed = @(Get-WinEvent -LogName Security -FilterXPath '*[System[EventID=4625 and TimeCreated[timediff(@SystemTime) <= 86400000]]]' -ErrorAction Stop)
  "Failed: $($failed.Count)"
} catch {
  if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { 'Failed: 0' }
  else { "COULD NOT CHECK: $($_.Exception.Message)" }
}

'   Successful logins from other computers in the last 7 days'
$query = "*[System[EventID=4624 and TimeCreated[timediff(@SystemTime) <= 604800000]] and EventData[Data[@Name='LogonType']='3' or Data[@Name='LogonType']='7' or Data[@Name='LogonType']='10']]"
try {
  $logins = @(Get-WinEvent -LogName Security -FilterXPath $query -MaxEvents 5000 -ErrorAction Stop |
    Select-Object TimeCreated, @{n='Account'; e={ $_.Properties[5].Value }}, @{n='From'; e={ $_.Properties[18].Value }} |
    Where-Object { $_.Account -notlike '*$' -and $_.Account -ne 'ANONYMOUS LOGON' -and $_.From -notin '', '-', '127.0.0.1', '::1' })
  if ($logins.Count -eq 0) { 'None found.' }
  $logins | Group-Object Account, From | ForEach-Object {
    [pscustomobject]@{ LastLogin=$_.Group[0].TimeCreated; Account=$_.Group[0].Account; From=$_.Group[0].From; Times=$_.Count }
  } | Sort-Object LastLogin -Descending | Format-Table -AutoSize
} catch {
  if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { 'None found.' }
  else { "COULD NOT CHECK: $($_.Exception.Message)" }
}

'== 3. Accounts that can be used, and administrators'
Get-LocalUser | Where-Object Enabled | Select-Object Name, LastLogon | Format-Table -AutoSize
Get-LocalGroupMember -SID 'S-1-5-32-544' | Select-Object Name, ObjectClass | Format-Table -AutoSize

'== 4. Missing updates (this can take a minute)'
$search = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher()
$missing = $search.Search('IsInstalled=0 and IsHidden=0 and Type=''Software''').Updates
"Missing: $($missing.Count)"
$missing | ForEach-Object { '  ' + $_.Title }
'Last restart: ' + (Get-CimInstance Win32_OperatingSystem).LastBootUpTime

'== 5. Firewall and virus protection'
Get-NetFirewallProfile | Select-Object Name, Enabled | Format-Table -AutoSize
Get-MpComputerStatus -ErrorAction SilentlyContinue | Select-Object RealTimeProtectionEnabled, AntivirusSignatureLastUpdated | Format-List

"== 6. Newest files in $Backups"
if (Test-Path $Backups) {
  Get-ChildItem $Backups -File -Recurse | Sort-Object LastWriteTime -Descending |
    Select-Object -First 5 LastWriteTime, Length, FullName | Format-Table -AutoSize
} else { "$Backups not found. Run again with -Backups and your own folder." }
