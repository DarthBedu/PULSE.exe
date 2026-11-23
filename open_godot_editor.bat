@echo off
echo Opening Godot 4 Editor for PULSE...
cd /d "%~dp0\godot"
if exist "C:\Godot\godot.exe" (
    "C:\Godot\godot.exe" -e --path "%~dp0godot"
) else (
    godot -e --path "%~dp0godot"
)
