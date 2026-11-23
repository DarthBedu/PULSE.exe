# PULSE firewall setup. Needs "Run as administrator" (Windows will ask you).
# What it does, in plain words:
#   1. Adds two "allow" rules: ports 5100 (bridge) and 11434 (Ollama), ONLY from the
#      addresses listed in settings.ps1 (home network + your phone on Tailscale).
#   2. Turns OFF two older, very wide rules that let python.exe accept connections
#      from ANY address on ANY port. (They are disabled, not deleted.)
#      To undo: Enable-NetFirewallRule -DisplayName "Python"
# Nothing is opened on your router, and nothing is reachable from the internet.
. "$PSScriptRoot\settings.ps1"
New-Item -ItemType Directory -Force $PULSE_LOGS | Out-Null
Start-Transcript "$PULSE_LOGS\firewall-setup.log" | Out-Null

$remote = $PULSE_ALLOW | Where-Object { $_ -notlike '127.*' }   # localhost never goes through the firewall

foreach ($r in @(
  @{ Name = 'PULSE bridge (home + Tailscale only)'; Port = $PULSE_BRIDGE_PORT },
  @{ Name = 'PULSE Ollama (home + Tailscale only)'; Port = $PULSE_OLLAMA_PORT })) {
  Get-NetFirewallRule -DisplayName $r.Name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
  New-NetFirewallRule -DisplayName $r.Name -Direction Inbound -Action Allow -Protocol TCP `
    -LocalPort $r.Port -RemoteAddress $remote -Profile Any | Out-Null
  Write-Host "Added rule: $($r.Name)  port $($r.Port)  from $($remote -join ', ')"
}

# Disable the old 'allow python from anywhere' rules
Get-NetFirewallApplicationFilter | Where-Object { $_.Program -match '\\python[0-9]*\\python\.exe$' } |
  Get-NetFirewallRule | Where-Object { $_.Action -eq 'Allow' -and $_.Enabled -eq 'True' } |
  ForEach-Object { Disable-NetFirewallRule -Name $_.Name; Write-Host "Disabled wide rule: $($_.DisplayName) ($($_.Profile))" }

Write-Host "`nDone."
Stop-Transcript | Out-Null
