# PULSE auto-start setup. Needs "Run as administrator" (Windows will ask you).
# What it does, in plain words:
#   1. Creates a Task Scheduler task "PULSE Server" that runs pulse-server.ps1 when the PC
#      starts, even before anyone signs in, as your own user. No password is stored.
#      If the supervisor itself ever crashes, Task Scheduler starts it again after 1 minute.
#   2. Adds firewall rules for Syncthing (port 22000, and 21027 for finding the phone on Wi-Fi),
#      again only from your home network and your phone on Tailscale.
# To remove later:  Unregister-ScheduledTask -TaskName 'PULSE Server'
. "$PSScriptRoot\settings.ps1"
New-Item -ItemType Directory -Force $PULSE_LOGS | Out-Null
Start-Transcript "$PULSE_LOGS\install-autostart.log" | Out-Null
$user = $args[0]                                   # your Windows user name, passed in by the caller

$action    = New-ScheduledTaskAction -Execute 'powershell.exe' `
             -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSScriptRoot\pulse-server.ps1`""
$trigger   = New-ScheduledTaskTrigger -AtStartup
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType S4U -RunLevel Limited
$settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable `
             -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit ([TimeSpan]::Zero) `
             -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName 'PULSE Server' -Action $action -Trigger $trigger -Principal $principal `
  -Settings $settings -Description 'PULSE home server: Ollama + bridge + Syncthing (C:\Work\pulse\server)' -Force | Out-Null
Write-Host "Task 'PULSE Server' registered for $user (starts at boot)."

# Let your own user start/stop the task without admin (read + run rights on this one task)
$svc = New-Object -ComObject 'Schedule.Service'; $svc.Connect()
$task = $svc.GetFolder('\').GetTask('PULSE Server')
$sid = (New-Object System.Security.Principal.NTAccount($user)).Translate([System.Security.Principal.SecurityIdentifier]).Value
$sddl = $task.GetSecurityDescriptor(0xF) + "(A;;GRGX;;;$sid)"
$task.SetSecurityDescriptor($sddl, 0)
Write-Host "Your user can start/stop the task."

$remote = $PULSE_ALLOW | Where-Object { $_ -notlike '127.*' }
foreach ($r in @(
  @{ Name = 'PULSE Syncthing TCP (home + Tailscale only)'; Proto = 'TCP'; Port = 22000 },
  @{ Name = 'PULSE Syncthing QUIC (home + Tailscale only)'; Proto = 'UDP'; Port = 22000 },
  @{ Name = 'PULSE Syncthing discovery (home only)'; Proto = 'UDP'; Port = 21027 })) {
  Get-NetFirewallRule -DisplayName $r.Name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
  New-NetFirewallRule -DisplayName $r.Name -Direction Inbound -Action Allow -Protocol $r.Proto `
    -LocalPort $r.Port -RemoteAddress $remote -Profile Any | Out-Null
  Write-Host "Added rule: $($r.Name)"
}
Write-Host "`nDone."
Stop-Transcript | Out-Null
