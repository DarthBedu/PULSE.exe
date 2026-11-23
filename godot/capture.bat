@echo off
set "APPDATA=c:\Work\pulse\godot\.appdata\Roaming"
set "LOCALAPPDATA=c:\Work\pulse\godot\.appdata\Local"
start "" wscript.exe c:\Work\pulse\godot\dismiss_alert.vbs
C:\Godot\godot.exe --verbose --path c:\Work\pulse\godot --auto-capture
