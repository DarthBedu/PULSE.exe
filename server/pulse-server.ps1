# PULSE home server supervisor (this PC only, NOT for the phone).
# It starts Ollama, the bridge and Syncthing, then checks them every 5 seconds and
# restarts whichever one has stopped. Task Scheduler runs this at startup.
# All settings come from settings.ps1 in this folder.
. "$PSScriptRoot\settings.ps1"
New-Item -ItemType Directory -Force $PULSE_LOGS | Out-Null
$ollamaExe = "$env:LOCALAPPDATA\Programs\Ollama\ollama.exe"
$python    = (Get-Command python).Source
$bridge    = Join-Path (Split-Path $PSScriptRoot) 'bridge.py'
# Syncthing (keeps the vault in step with the phone). Installed by winget; the folder name has the version in it.
$syncthing = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\Syncthing.Syncthing*" -Recurse -Filter syncthing.exe -ErrorAction SilentlyContinue |
             Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName

function Log($msg) { "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $msg" | Add-Content "$PULSE_LOGS\supervisor.log" }

# Settings handed to the two programs (environment variables)
$env:OLLAMA_HOST = "127.0.0.1:$PULSE_OLLAMA_PORT"   # this PC only; devices reach it through pulse-web.py
$env:OLLAMA_MAX_LOADED_MODELS = '2'   # chat model (graphics card) + deep model (RAM) both stay loaded: no slow switching
# Unload the model from graphics memory after 30 minutes without a chat. While loaded it uses graphics
# memory but no extra power (measured: ~6 W idle either way); reloading takes about 14 seconds.
$env:OLLAMA_KEEP_ALIVE = '30m'
$env:PULSE_ROLE  = 'server'                        # phone-only routes are switched off here
$env:PULSE_BIND  = '127.0.0.1'                     # this PC only; devices reach it through pulse-web.py
$env:PULSE_ALLOW = $PULSE_ALLOW -join ','
$env:PULSE_MODEL = $PULSE_MODEL
$env:PULSE_DEEP_MODEL = $PULSE_DEEP_MODEL
$env:PULSE_OWNER = $PULSE_OWNER
$env:PULSE_DEVICES = $PULSE_DEVICES
$env:PULSE_WEB_PORT = "$PULSE_WEB_PORT"
$tailscale = 'C:\Program Files\Tailscale\tailscale.exe'
$webpy     = Join-Path $PSScriptRoot 'pulse-web.py'
$env:PULSE_VAULT = $PULSE_VAULT
New-Item -ItemType Directory -Force $PULSE_VAULT | Out-Null

function Start-Logged($name, $exe, $argList) {
  # keep the previous log as .old, then start the program with its output in logs\<name>.log
  foreach ($ext in 'log', 'err.log') {
    $f = "$PULSE_LOGS\$name.$ext"
    if (Test-Path $f) { Move-Item $f "$f.old" -Force }
  }
  Log "starting $name"
  $p = Start-Process -FilePath $exe -ArgumentList $argList -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput "$PULSE_LOGS\$name.log" -RedirectStandardError "$PULSE_LOGS\$name.err.log"
  $null = $p.Handle      # keep a handle so the exit code can be read later
  $p
}

function Warm-Model {
  # load the model into the graphics card once, so the first chat is quick
  try {
    $body = @{ model = $PULSE_MODEL; prompt = ''; keep_alive = '30m' } | ConvertTo-Json
    Invoke-RestMethod "http://127.0.0.1:$PULSE_OLLAMA_PORT/api/generate" -Method Post -Body $body -TimeoutSec 300 | Out-Null
    Log "model $PULSE_MODEL loaded"
  } catch { Log "warm-up failed: $_" }
}

function Stop-Children {
  # stops Ollama, the bridge and Syncthing (also copies left over from an earlier run)
  Get-Process ollama, 'ollama app', syncthing -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
  Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'bridge\.py|pulse-web\.py' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

$stopFlag = "$PSScriptRoot\STOP"     # pulsectl.ps1 stop creates this file; the supervisor then exits cleanly
Remove-Item $stopFlag -ErrorAction SilentlyContinue
Stop-Children; Start-Sleep 2
Log "supervisor started (model $PULSE_MODEL, vault $PULSE_VAULT)"
$ollama = $null; $br = $null; $sync = $null; $web = $null
while ($true) {
  if (Test-Path $stopFlag) {
    Log "stop requested, stopping everything"
    Stop-Children; Remove-Item $stopFlag -ErrorAction SilentlyContinue
    exit 0                             # exit code 0 = Task Scheduler does not restart it
  }
  if ($syncthing -and (-not $sync -or $sync.HasExited)) {
    if ($sync) { Log "syncthing stopped (exit $($sync.ExitCode)), restarting" }
    # web page for Syncthing settings stays on this PC only (127.0.0.1:8384)
    $sync = Start-Logged 'syncthing' $syncthing @('serve', '--no-browser', '--no-restart', '--no-upgrade', '--gui-address=127.0.0.1:8384')
  }
  if (-not $ollama -or $ollama.HasExited) {
    if ($ollama) { Log "ollama stopped (exit $($ollama.ExitCode)), restarting" }
    $ollama = Start-Logged 'ollama' $ollamaExe @('serve')
    # no model load here: it loads on your first chat, so an idle PC stays free
  }
  # Give every PULSE process "below normal" priority, so your apps win when the CPU is busy.
  # Checked each loop, because Ollama starts a helper process when it loads a model.
  Get-Process -Name 'ollama*', 'syncthing' -ErrorAction SilentlyContinue | Where-Object { $_.PriorityClass -ne 'BelowNormal' } |
    ForEach-Object { try { $_.PriorityClass = 'BelowNormal' } catch {} }
  Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'bridge\.py|pulse-web\.py' } |
    ForEach-Object { try { (Get-Process -Id $_.ProcessId).PriorityClass = 'BelowNormal' } catch {} }
  if (-not $br -or $br.HasExited) {
    if ($br) { Log "bridge stopped (exit $($br.ExitCode)), restarting" }
    $br = Start-Logged 'bridge' $python @('-u', "`"$bridge`"")
  }
  if (-not $web -or $web.HasExited) {
    if ($web) { Log "web stopped (exit $($web.ExitCode)), restarting" }
    $web = Start-Logged 'web' $python @('-u', "`"$webpy`"")
    # Tailscale Serve: HTTPS on your tailnet only. Stays set after reboots; running it again is harmless.
    $serve = & $tailscale serve --bg --https=$PULSE_HTTPS_PORT "http://127.0.0.1:$PULSE_WEB_PORT" 2>&1
    Log "tailscale serve: $serve"
  }
  Start-Sleep 5
}
