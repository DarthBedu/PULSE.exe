# PULSE control: start, stop, restart, status, logs, test.  No admin needed.
#   powershell -ExecutionPolicy Bypass -File C:\Work\pulse\server\pulsectl.ps1 status
param([ValidateSet('start', 'stop', 'restart', 'status', 'logs', 'test')] [string]$cmd = 'status')
. "$PSScriptRoot\settings.ps1"

function Stop-Pulse {
  New-Item "$PSScriptRoot\STOP" -ItemType File -Force | Out-Null      # ask the supervisor to stop cleanly
  for ($i = 0; $i -lt 20 -and (Test-Path "$PSScriptRoot\STOP"); $i++) { Start-Sleep 1 }
  Remove-Item "$PSScriptRoot\STOP" -ErrorAction SilentlyContinue
  "Stopped."
}
function Start-Pulse { Start-ScheduledTask -TaskName 'PULSE Server'; "Starting... (the model takes ~20 s to load)" }
function Show-Status {
  $t = Get-ScheduledTask -TaskName 'PULSE Server' -ErrorAction SilentlyContinue
  "Task       : " + $(if ($t) { $t.State } else { 'not installed' })
  foreach ($s in @(@{ N = 'Ollama'; U = "http://127.0.0.1:$PULSE_OLLAMA_PORT/api/version" },
                   @{ N = 'Bridge'; U = "http://127.0.0.1:$PULSE_BRIDGE_PORT/status" },
                   @{ N = 'Syncthing'; U = 'http://127.0.0.1:8384/rest/noauth/health' })) {
    try { Invoke-RestMethod $s.U -TimeoutSec 3 | Out-Null; "{0,-11}: running" -f $s.N } catch { "{0,-11}: DOWN" -f $s.N }
  }
  "Model      : $PULSE_MODEL"
  "Phone uses : $((Get-NetIPAddress -InterfaceAlias Tailscale -AddressFamily IPv4 -ErrorAction SilentlyContinue).IPAddress) (Tailscale)"
}

switch ($cmd) {
  'start'   { Start-Pulse }
  'stop'    { Stop-Pulse }
  'restart' { Stop-Pulse; Start-Sleep 2; Start-Pulse }
  'status'  { Show-Status }
  'logs'    { foreach ($f in 'supervisor.log', 'bridge.log', 'bridge.err.log', 'ollama.err.log') {
                "===== $f (last 15 lines)"; Get-Content "$PULSE_LOGS\$f" -Tail 15 -ErrorAction SilentlyContinue } }
  'test'    { python "$PSScriptRoot\test_server.py" }
}
