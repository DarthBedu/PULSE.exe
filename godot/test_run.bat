@echo off
set "APPDATA=c:\Work\pulse\godot\.appdata\Roaming"
set "LOCALAPPDATA=c:\Work\pulse\godot\.appdata\Local"
C:\Godot\godot.exe --verbose --path c:\Work\pulse\godot scenes/onboarding/boot_splash.tscn > c:\Work\pulse\godot\out.txt 2>&1
