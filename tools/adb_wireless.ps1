<#
  Wireless adb to the phone over Tailscale, then optionally install the Godot APK.

  First time (once per phone boot):
    Option A, with a USB cable once:   .\adb_wireless.ps1 -Tcpip          (phone plugged in, USB debugging on)
    Option B, no cable (Android 11+):  Phone > Developer options > Wireless debugging > Pair device with pairing code
                                       .\adb_wireless.ps1 -Pair 100.x.x.x:PAIRPORT -Code 123456
  After that:
    .\adb_wireless.ps1                 connect only
    .\adb_wireless.ps1 -Install        connect and install godot\build\pulse_tensorgrid.apk
    .\adb_wireless.ps1 -Port 41234     use the port shown on the Wireless debugging screen (changes after a reboot)
#>
param(
  [string]$PhoneName = 's24',     # part of the phone's name in Tailscale
  [int]$Port = 5555,
  [string]$Pair = '',             # ip:port of the pairing dialog
  [string]$Code = '',             # six digit pairing code
  [switch]$Tcpip,
  [switch]$Install
)
$ErrorActionPreference = 'Stop'
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$ts  = 'C:\Program Files\Tailscale\tailscale.exe'
$apk = Join-Path $PSScriptRoot '..\godot\build\pulse_tensorgrid.apk'

function Get-PhoneIp {
  $j = & $ts status --json | ConvertFrom-Json
  $peers = @($j.Peer.PSObject.Properties | ForEach-Object { $_.Value } | Where-Object { $_.OS -eq 'android' -and $_.HostName -like "*$PhoneName*" })
  if ($peers.Count -eq 0) { throw "No Android device with '$PhoneName' in its name in Tailscale." }
  $on = @($peers | Where-Object { $_.Online })
  if ($on.Count -eq 0) { throw "Phone ($($peers[0].HostName)) is offline in Tailscale. Open the Tailscale app on the phone and turn it on." }
  return $on[0].TailscaleIPs[0]
}

if ($Tcpip) {
  & $adb tcpip $Port
  Start-Sleep 2
}
$ip = Get-PhoneIp
Write-Host "Phone on Tailscale: $ip"

if ($Pair -ne '') {
  if ($Code -eq '') { throw 'Give the six digit code with -Code.' }
  & $adb pair $Pair $Code
}

$target = "${ip}:$Port"
& $adb connect $target
& $adb devices -l

if ($Install) {
  if (-not (Test-Path $apk)) { throw "APK not found: $apk" }
  & $adb -s $target install -r $apk
}
