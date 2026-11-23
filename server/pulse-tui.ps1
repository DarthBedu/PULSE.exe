# PULSE control panel: a text screen (TUI) to see, start, stop and reset the PULSE home server.
# Made for SSH: connect to this PC, then type   pulse-tui   (or run the .cmd next to this file).
#   C:\Work\pulse\server\pulse-tui.cmd
# It does not install anything and does not change any setting. It only uses what is already here:
#   pulsectl.ps1 (start / stop / restart) and the supervisor task "PULSE Server".
# Keys:  S start   X stop   R restart   F force reset (when stuck)   L logs   T run the server checks   Q quit
# Other ways to run it:
#   pulse-tui.ps1 -Once          print the status once and exit (no screen, no keys)
#   pulse-tui.ps1 -Keys "lq"     test hook: feed these keys instead of the keyboard
param([switch]$Once, [string]$Keys = '')
$ErrorActionPreference = $(if ($env:PULSE_TUI_DEBUG) { "Continue" } else { "SilentlyContinue" })
. "$PSScriptRoot\settings.ps1"        # ports, logs folder, model name: the one place settings live

$E = [char]27                          # the "escape" character that starts colour and cursor codes
$CTL = Join-Path $PSScriptRoot 'pulsectl.ps1'
$TASK = 'PULSE Server'
$DOT = [string][char]0x25CF            # a round dot (written as a code so the file stays plain text)
$script:msgs = New-Object System.Collections.ArrayList
$script:snap = $null
$script:note = ''                      # "working..." line
$script:prompt = ''                    # a yes/no question being asked
$script:scripted = $Keys.Length -gt 0
$script:keyQueue = New-Object System.Collections.Queue
foreach ($c in $Keys.ToCharArray()) { $script:keyQueue.Enqueue($c) }

# ---------- small helpers ----------
function Get-Width  { try { [Math]::Max(40, [Console]::WindowWidth - 1) } catch { 79 } }
function Get-Height { try { [Math]::Max(14, [Console]::WindowHeight) } catch { 24 } }
function Fit([string]$s, [int]$w) { if ($s.Length -gt $w) { $s.Substring(0, [Math]::Max(0, $w - 3)) + '...' } else { $s } }
function Add-Msg([string]$text, [string]$kind = '') {
  [void]$script:msgs.Add(@{ t = (Get-Date -Format 'HH:mm:ss'); text = $text; kind = $kind })
  if ($script:msgs.Count -gt 200) { $script:msgs.RemoveAt(0) }
}

# Some SSH consoles need "colour codes on" switched on before they understand them (harmless if already on)
function Enable-Vt {
  try {
    Add-Type -Namespace PulseTui -Name Con -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern System.IntPtr GetStdHandle(int n);
[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern bool GetConsoleMode(System.IntPtr h, out int m);
[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern bool SetConsoleMode(System.IntPtr h, int m);
'@
    $h = [PulseTui.Con]::GetStdHandle(-11); $m = 0
    if ([PulseTui.Con]::GetConsoleMode($h, [ref]$m)) { [void][PulseTui.Con]::SetConsoleMode($h, ($m -bor 4)) }
  } catch {}
}

# ---------- what is running ----------
function Test-Port([int]$port) {
  $c = New-Object System.Net.Sockets.TcpClient
  try {
    $iar = $c.BeginConnect('127.0.0.1', $port, $null, $null)
    return [bool]($iar.AsyncWaitHandle.WaitOne(400) -and $c.Connected)
  } catch { return $false } finally { $c.Close() }
}
function Get-Snapshot {
  $s = @{}
  $t = Get-ScheduledTask -TaskName $TASK
  $s.task = if ($t) { [string]$t.State } else { 'not installed' }
  $s.ollama = Test-Port $PULSE_OLLAMA_PORT
  $s.bridge = Test-Port $PULSE_BRIDGE_PORT
  $s.web = Test-Port $PULSE_WEB_PORT
  $s.sync = Test-Port 8384
  $s.models = @()
  if ($s.ollama) {
    try {
      $ps = Invoke-RestMethod "http://127.0.0.1:$PULSE_OLLAMA_PORT/api/ps" -TimeoutSec 2
      foreach ($m in $ps.models) {
        $pct = if ($m.size -gt 0) { [int](100 * $m.size_vram / $m.size) } else { 0 }
        $s.models += ('{0} (graphics card {1}%)' -f $m.name, $pct)
      }
    } catch {}
  }
  $s.ip = (Get-NetIPAddress -InterfaceAlias Tailscale -AddressFamily IPv4).IPAddress
  return $s
}

# ---------- drawing ----------
function Dot($up, [string]$warn = '') {
  if ($up) { "$E[32m$DOT$E[0m" } elseif ($warn) { "$E[33m$DOT$E[0m" } else { "$E[31m$DOT$E[0m" }
}
function Draw {
  $w = Get-Width; $h = Get-Height; $s = $script:snap
  $rule = '-' * ($w - 2)
  $rows = New-Object System.Collections.ArrayList
  [void]$rows.Add(" $E[1;33mPULSE CONTROL PANEL$E[0m  $E[90m$(Get-Date -Format 'ddd d MMM  HH:mm:ss')$E[0m")
  [void]$rows.Add(" $E[90m$rule$E[0m")
  if ($s) {
    $taskUp = $s.task -eq 'Running'
    [void]$rows.Add(" $(Dot $taskUp)  Supervisor task   $($s.task)")
    [void]$rows.Add(" $(Dot $s.ollama)  Ollama (AI)      $(if ($s.ollama) { 'running' } else { 'DOWN' })")
    [void]$rows.Add(" $(Dot $s.bridge)  Bridge           $(if ($s.bridge) { 'running' } else { 'DOWN' })")
    [void]$rows.Add(" $(Dot $s.web)  Web (phone)      $(if ($s.web) { 'running' } else { 'DOWN' })")
    [void]$rows.Add(" $(Dot $s.sync)  Syncthing        $(if ($s.sync) { 'running' } else { 'DOWN' })")
    $mt = if (@($s.models).Count) { (@($s.models) -join ', ') } else { 'none loaded (loads on the first chat)' }
    [void]$rows.Add("    Model in memory  " + (Fit $mt ($w - 22)))
    [void]$rows.Add("    Tailscale        $(if ($s.ip) { $s.ip } else { 'not found' })")
    $all = $taskUp -and $s.ollama -and $s.bridge -and $s.web
    [void]$rows.Add("    Overall          $(if ($all) { "$E[32mall good$E[0m" } elseif ($s.ollama -or $s.bridge -or $s.web) { "$E[33mpartly up$E[0m" } else { "$E[31mstopped$E[0m" })")
  } else { [void]$rows.Add('  checking...') }
  [void]$rows.Add(" $E[90m$rule$E[0m")
  [void]$rows.Add(" $E[1m[S]$E[0m Start   $E[1m[X]$E[0m Stop   $E[1m[R]$E[0m Restart   $E[1m[F]$E[0m Force reset (when stuck)")
  [void]$rows.Add(" $E[1m[L]$E[0m Logs   $E[1m[T]$E[0m Tests   $E[1m[Q]$E[0m Quit")
  [void]$rows.Add(" $E[90m$rule$E[0m")
  $room = [Math]::Max(2, $h - $rows.Count - 2)
  $start = [Math]::Max(0, $script:msgs.Count - $room)
  for ($i = $start; $i -lt $script:msgs.Count; $i++) {
    $m = $script:msgs[$i]
    $col = if ($m.kind -eq 'warn') { '33' } elseif ($m.kind -eq 'bad') { '31' } else { '0' }
    [void]$rows.Add(" $E[90m$($m.t)$E[0m $E[${col}m" + (Fit $m.text ($w - 12)) + "$E[0m")
  }
  while ($rows.Count -lt $h - 1) { [void]$rows.Add('') }
  if ($script:prompt) { [void]$rows.Add(" $E[1;33m" + (Fit $script:prompt ($w - 2)) + "$E[0m") }
  elseif ($script:note) { [void]$rows.Add(" $E[36m" + (Fit $script:note ($w - 2)) + "$E[0m") }
  else { [void]$rows.Add(" $E[90mStatus refreshes every 5 seconds.$E[0m") }
  [Console]::Write("$E[H" + ($rows -join "$E[K`r`n") + "$E[K$E[J")
}

# ---------- keys ----------
function Read-Key([int]$waitMs) {      # one key as text (upper case), 'ESC', 'ENTER', or '' if nothing came in time
  $end = (Get-Date).AddMilliseconds($waitMs)
  while ((Get-Date) -lt $end) {
    if ($script:scripted) {
      if ($script:keyQueue.Count) { return ([string]$script:keyQueue.Dequeue()).ToUpper() } else { return 'Q' }
    }
    if ([Console]::KeyAvailable) {
      $k = [Console]::ReadKey($true)
      if ($k.Key -eq 'Escape') { return 'ESC' }
      if ($k.Key -eq 'Enter') { return 'ENTER' }
      return ([string]$k.KeyChar).ToUpper()
    }
    Start-Sleep -Milliseconds 80
  }
  return ''
}
function Confirm([string]$question) {
  $script:prompt = $question + '  [y/N]'
  Draw
  $k = Read-Key 60000
  $script:prompt = ''
  if ($k -eq 'Y') { return $true }
  Add-Msg 'Cancelled.'
  return $false
}

# ---------- actions ----------
function Wait-Ready([int]$timeout = 60) {   # redraw once a second until everything answers
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt $timeout) {
    $script:snap = Get-Snapshot
    $script:note = 'Waiting for the server to come up... {0} s (the model loads on the first chat)' -f [int]((Get-Date) - $t0).TotalSeconds
    Draw
    if ($script:snap.ollama -and $script:snap.bridge -and $script:snap.web) {
      $script:note = ''; Add-Msg 'Ollama, bridge and web are up.'; return $true
    }
    Start-Sleep -Milliseconds 600
  }
  $script:note = ''
  Add-Msg "Not everything came up within $timeout s. Open Logs (L) to see why." 'warn'
  return $false
}
function Run-Ctl([string]$cmd) {            # the same pulsectl.ps1 you use by hand
  $script:note = "Running pulsectl $cmd ... (a stop can take up to 20 s)"
  Draw
  $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $CTL $cmd 2>&1
  $script:note = ''
  foreach ($l in @($out)) { if ("$l".Trim()) { Add-Msg "$l" } }
}
# The bridge and web proxy are python programs. Windows hides the command line of programs started by the
# startup task from an SSH session, so they are found by the port they listen on instead (used to check nothing is left).
function Get-BridgeProcs {
  $ids = @()
  foreach ($port in @($PULSE_BRIDGE_PORT, $PULSE_WEB_PORT)) {
    $ids += @(Get-NetTCPConnection -LocalPort $port -State Listen | ForEach-Object { $_.OwningProcess })
  }
  @($ids | Sort-Object -Unique | ForEach-Object { Get-Process -Id $_ } | Where-Object { $_.ProcessName -match 'python' })
}
function Do-Start {
  if ($script:snap.task -eq 'Running' -and $script:snap.bridge) { Add-Msg 'Already running. Use Restart (R) to restart it.'; return }
  Run-Ctl 'start'; [void](Wait-Ready 90)
}
function Do-Stop {
  if (-not (Confirm 'Stop PULSE? The phone cannot use IRIS until you start it again.')) { return }
  Run-Ctl 'stop'; Add-Msg 'Stopped. Press S to start it again.'
}
function Do-Restart {
  if (-not (Confirm 'Restart PULSE? It is back in about 30 seconds.')) { return }
  Run-Ctl 'restart'; [void](Wait-Ready 90)
}
function Do-Force {                         # for when a normal stop or restart does not work
  if (-not (Confirm 'FORCE RESET: stop everything the hard way, then start fresh. Only when stuck.')) { return }
  $script:note = 'Force reset in progress (about 30 s)...'; Draw
  # 1. ask politely first (the same STOP file pulsectl uses), up to 10 s
  New-Item "$PSScriptRoot\STOP" -ItemType File -Force | Out-Null
  for ($i = 0; $i -lt 10 -and (Test-Path "$PSScriptRoot\STOP"); $i++) { Start-Sleep -Seconds 1 }
  # 2. still there? stop the startup task itself (Task Scheduler then ends everything it started)
  if ((Get-ScheduledTask -TaskName $TASK).State -eq 'Running') {
    Add-Msg 'The supervisor did not stop by itself. Stopping the startup task...' 'warn'
    Stop-ScheduledTask -TaskName $TASK
    Start-Sleep -Seconds 3
  }
  Remove-Item "$PSScriptRoot\STOP"
  # 3. check nothing is left (an SSH login may not be allowed to end the startup programs directly)
  $left = @(Get-Process ollama, syncthing).Count + (Get-BridgeProcs).Count
  if ($left) {
    Add-Msg "$left program(s) are still running and this login may not stop them. Open an ADMIN PowerShell on the PC and run:" 'bad'
    Add-Msg 'Stop-Process -Name ollama,syncthing,python -Force   (then press S here)' 'bad'
    return
  }
  Start-ScheduledTask -TaskName $TASK
  Add-Msg 'Everything was stopped. Starting the supervisor again.'
  [void](Wait-Ready 90)
}

$LOGFILES = @('supervisor.log', 'bridge.log', 'bridge.err.log', 'web.err.log', 'ollama.err.log', 'syncthing.err.log')
function Show-Logs {
  $i = 0
  while ($true) {
    $w = Get-Width; $h = Get-Height
    $tabs = for ($n = 0; $n -lt $LOGFILES.Count; $n++) {     # short names so the row fits a narrow SSH window
      $short = $LOGFILES[$n] -replace '\.log$', '' -replace 'supervisor', 'super' -replace 'syncthing', 'sync' -replace 'ollama', 'ai'
      if ($n -eq $i) { "$E[7m $($n + 1) $short $E[0m" } else { "$E[90m$($n + 1) $short$E[0m" }
    }
    $rows = New-Object System.Collections.ArrayList
    [void]$rows.Add(" $E[1;33mLOGS$E[0m  $E[90m(last lines, refreshes every 5 s)$E[0m")
    [void]$rows.Add(' ' + ($tabs -join ' '))
    [void]$rows.Add(" $E[90m" + ('-' * ($w - 2)) + "$E[0m")
    $path = Join-Path $PULSE_LOGS $LOGFILES[$i]
    $lines = @(Get-Content $path -Tail ([Math]::Max(5, $h - 6)))
    if (-not $lines.Count) { $lines = @('(empty or not found)') }
    foreach ($l in $lines) { [void]$rows.Add(' ' + (Fit $l ($w - 2))) }
    while ($rows.Count -lt $h - 1) { [void]$rows.Add('') }
    [void]$rows.Add(" $E[90m[1-6] switch file   [R] refresh   [Esc] back$E[0m")
    [Console]::Write("$E[H" + ($rows -join "$E[K`r`n") + "$E[K$E[J")
    $k = Read-Key 5000
    if ($k -eq 'ESC' -or $k -eq 'Q') { return }
    if ($k -match '^[1-6]$') { $i = [int]$k - 1 }
  }
}
function Run-Tests {                        # the read-only checks in test_server.py, shown in the normal screen
  [Console]::Write("$E[?1049l$E[?25h")
  Write-Host 'Running the server checks (read-only, can take a minute)...'
  Write-Host ''
  python "$PSScriptRoot\test_server.py"
  Write-Host ''
  if (-not $script:scripted) { Write-Host 'Press any key to go back.'; [void](Read-Key 600000) }
  [Console]::Write("$E[?1049h$E[?25l")
  Add-Msg 'Server checks finished (see the screen output above if you want it again: run T).'
}

# ---------- plain mode (-Once, or when there is no real keyboard) ----------
function Show-Plain {
  $s = Get-Snapshot
  'PULSE status'
  'Supervisor task : ' + $s.task
  'Ollama          : ' + $(if ($s.ollama) { 'running' } else { 'DOWN' })
  'Bridge          : ' + $(if ($s.bridge) { 'running' } else { 'DOWN' })
  'Web (phone)     : ' + $(if ($s.web) { 'running' } else { 'DOWN' })
  'Syncthing       : ' + $(if ($s.sync) { 'running' } else { 'DOWN' })
  'Model in memory : ' + $(if (@($s.models).Count) { @($s.models) -join ', ' } else { 'none loaded' })
  'Tailscale       : ' + $(if ($s.ip) { $s.ip } else { 'not found' })
}
$interactive = $script:scripted -or (-not ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected))
if ($Once -or -not $interactive) {
  if (-not $Once) { 'No keyboard screen here (input or output is redirected), so this is the plain status:' }
  Show-Plain
  exit 0
}

# ---------- main screen ----------
Enable-Vt
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
[Console]::Write("$E[?1049h$E[?25l")        # own screen (your SSH scroll-back stays clean), cursor hidden
try {
  Add-Msg 'Ready. Press a key from the list above.'
  $script:snap = Get-Snapshot
  $quit = $false
  while (-not $quit) {
    Draw
    $k = Read-Key 5000
    switch ($k) {
      'S' { Do-Start }
      'X' { Do-Stop }
      'R' { Do-Restart }
      'F' { Do-Force }
      'L' { Show-Logs }
      'T' { Run-Tests }
      'Q' { $quit = $true }
      'ESC' { $quit = $true }
    }
    if (-not $quit) { $script:snap = Get-Snapshot }
  }
} finally {
  [Console]::Write("$E[0m$E[?25h$E[?1049l")   # give the screen and cursor back
}
