@echo off
rem PULSE control panel (text screen). Works over SSH: type   C:\Work\pulse\server\pulse-tui.cmd
rem Extra words go to the script, for example:  pulse-tui.cmd -Once
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0pulse-tui.ps1" %*
