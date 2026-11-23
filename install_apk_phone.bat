@echo off
echo ===================================================
echo   Installing PULSE to Android Phone (via ADB)
echo ===================================================
set "APK=%~dp0godot\build\pulse_tensorgrid.apk"

if not exist "%APK%" (
    echo Error: %APK% not found!
    echo Please export in Godot first (Project - Export - Android).
    pause
    exit /b 1
)

echo Checking connected devices...
adb devices
echo.
echo Installing %APK% ...
adb install -r "%APK%"
if %ERRORLEVEL% EQU 0 (
    echo.
    echo [SUCCESS] App installed on phone! Enjoy testing.
) else (
    echo.
    echo [FAILED] Make sure phone is connected with USB Debugging enabled.
)
pause
