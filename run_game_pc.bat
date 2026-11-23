@echo off
echo Starting PULSE in Godot 4...
cd /d "%~dp0\godot"
if exist "C:\Godot\godot.exe" (
    "C:\Godot\godot.exe" --path "%~dp0godot"
) else (
    godot --path "%~dp0godot"
)
pause
