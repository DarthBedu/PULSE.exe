# PULSE home server settings (this PC only). Change values here, then restart:
#   powershell -ExecutionPolicy Bypass -File C:\Work\pulse\server\pulse-server.ps1 -Restart
# Every other server script reads this file, so this is the ONE place to change things.

# Chat model the pages use (also written into the pages' config on the phone).
# qwen3:4b-instruct keeps the persona best (5/5 emotion tags, ~33 tokens/s).
# qwen2.5:3b is faster (~73 tokens/s) but follows the persona less reliably.
$PULSE_MODEL = 'qwen3:4b-instruct'
# Optional bigger model for complex questions only (empty = use the same model in 'deep' mode).
# 13 Nov 2026: qwen3:8b with step-by-step thinking, run from RAM only (the chat model keeps the graphics card).
# Tested: correct where qwen3.5:4b and llama3 8B were wrong; about 30-90 s per deep answer. Set to '' to switch off.
$PULSE_DEEP_MODEL = 'qwen3:8b'

# Obsidian vault folder on this PC (synced from the phone with Syncthing).
# Memory is kept in <vault>\PULSE\Memory.md, exactly like on the phone.
$PULSE_VAULT = "$env:USERPROFILE\Documents\PulseVault"

# Who may connect. Anything else is refused by the firewall AND by the bridge.
#   127.0.0.1         this PC
#   192.168.100.0/24  your home network
#   100.79.146.127/32 your phone over Tailscale (haikals-s24-1)
#   100.93.198.40/32  this PC's own Tailscale address (for self-tests)
$PULSE_ALLOW = @(
  '127.0.0.1/32',
  '192.168.100.0/24',
  '100.79.146.127/32',
  '100.93.198.40/32'
)

# Ports. The services listen on this PC only; the PC web address (below) is the only way in.
$PULSE_BRIDGE_PORT = 5100
$PULSE_OLLAMA_PORT = 11434
$PULSE_WEB_PORT = 8090

# Your Tailscale login (only this account may open PULSE; other tailnet users are refused).
$PULSE_OWNER = 'darthbedu@github'
# Only these devices may open PULSE (their Tailscale addresses): your phone haikals-s24-1 and this PC.
# Your other devices on the same account are refused. To allow another device, add its 100.x.x.x
# address here (see 'tailscale status'), then run pulsectl.ps1 restart. Empty = any device on your account.
$PULSE_DEVICES = '100.79.146.127,100.93.198.40'

# HTTPS address on your Tailscale network, port 8443 (tailnet only; NOT Funnel = not public).
# Port 443 is already used by another service on this PC, so PULSE uses 8443.
$PULSE_HTTPS_PORT = 8443

# Where logs go.
$PULSE_LOGS = "$PSScriptRoot\logs"
