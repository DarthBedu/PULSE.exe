# Makes Syncthing private: run once after Syncthing has started (the supervisor starts it).
# In plain words: Syncthing will NOT look up your phone through internet servers, will NOT
# send your files through internet relays, will NOT open router ports (UPnP), and will NOT
# send usage statistics. It only talks to your phone directly: home Wi-Fi or Tailscale.
$st = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\Syncthing.Syncthing*" -Recurse -Filter syncthing.exe |
      Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
& $st cli config options global-ann-enabled set false   # no internet discovery servers
& $st cli config options relays-enabled set false       # no internet relays
& $st cli config options natenabled set false           # no UPnP router port opening
& $st cli config options uraccepted set -- -1           # no usage reporting
& $st cli config options crash-reporting-enabled set false
& $st cli config options local-ann-enabled set true     # find the phone on home Wi-Fi
"Syncthing private settings applied. This PC's device ID (enter it on the phone):"
& $st device-id
