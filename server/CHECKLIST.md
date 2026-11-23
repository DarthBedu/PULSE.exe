# PULSE home server: checklist

## Open PULSE on the phone
1. Make sure **Tailscale is connected** on the phone (signed in as `DarthBedu@github`).
2. Open this in the phone browser:

   **https://haikal.tailf6c4ab.ts.net:8443/**

   Bookmark it. The pet is at `/pulse.html`, persona at `/persona.html`, vault at `/vault.html`.
   Only your Tailscale account can open it. It is not on the internet.

Reminders and calendar are paused for now (they need the phone's own bridge).

## Start / stop / status (on the PC, in PowerShell; no admin needed)
```
cd C:\Work\pulse\server
powershell -ExecutionPolicy Bypass -File pulsectl.ps1 status
powershell -ExecutionPolicy Bypass -File pulsectl.ps1 stop
powershell -ExecutionPolicy Bypass -File pulsectl.ps1 start
powershell -ExecutionPolicy Bypass -File pulsectl.ps1 restart
powershell -ExecutionPolicy Bypass -File pulsectl.ps1 test
```
It starts by itself when the PC boots. If a part crashes, it comes back within about 15 seconds.

## Logs
`pulsectl.ps1 logs` shows the last lines. Full logs are in `C:\Work\pulse\server\logs\`:
`supervisor.log` (starts and crashes), `web.log` (refused visits), `bridge.log`, `ollama.err.log`, `syncthing.log`.

## Power
- The model loads on your first chat and unloads after 5 minutes without one.
- All PULSE processes run at "below normal" priority, so your apps win when the PC is busy.

## Change the model
1. `ollama pull <name>` on the PC.
2. Set `$PULSE_MODEL` in `server\settings.ps1`, then `pulsectl.ps1 restart`.

## Vault sync (Syncthing), one time
1. On the PC, open **http://127.0.0.1:8384** (this PC only). Device ID:
   `OB5A44U-EU6LIRF-R56TMKP-25OFEBE-LBXJ3BY-TYX473R-6BOKPWV-HW5NWQE`
2. On the phone (Syncthing-Fork): add that device at `tcp://100.93.198.40:22000`, share `PulseVault`.

## Good to know
- Web search stays OFF until you press the Web button. It's the only thing that goes out to the internet.
- The Ollama and bridge firewall rules from before are no longer needed (those services now listen on this PC only). They are harmless; you can delete the two rules named "PULSE bridge" and "PULSE Ollama" in Windows Firewall.
- To add a second device later (laptop), it must sign in to the same Tailscale account, then use the same address.
- Undo: originals are in `C:\Work\pulse\backup-2026-11-12`.

## Security: who can open PULSE (updated 13 Nov 2026)
- Nothing is on the internet: Ollama, the bridge and the web page listen on 127.0.0.1 only; Tailscale Serve
  (port 8443, tailnet only, Funnel OFF) is the only way in.
- The page only answers your Tailscale login (`$PULSE_OWNER`) **and** only these devices (`$PULSE_DEVICES` in
  settings.ps1): your phone haikals-s24-1 (100.79.146.127) and this PC (100.93.198.40). Your other devices are refused.
- New phone or reinstalled Tailscale? Its 100.x address changes: run `tailscale status`, put the new address in
  `$PULSE_DEVICES`, then `pulsectl.ps1 restart`.
- Refused attempts are written to `server\logs\web.log` (login + device address).
- Lost your phone? Remove it in the Tailscale admin console (https://login.tailscale.com/admin/machines): access stops at once.

## Bigger brain (added 13 Nov 2026)
- `qwen3:8b` (5.2 GB) answers when you tap **Think harder (bigger brain)**. It runs from RAM only, with
  step-by-step thinking; about 1-2.5 minutes per answer. Everyday chat stays on `qwen3:4b-instruct` (graphics card).
- Both stay loaded (`OLLAMA_MAX_LOADED_MODELS = 2`), using about 8 GB of RAM in total.
- Switch it off: set `$PULSE_DEEP_MODEL = ''` in settings.ps1 and run `pulsectl.ps1 restart`.
  Remove the download: `ollama rm qwen3:8b`.
