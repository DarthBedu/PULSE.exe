#!/bin/bash
# Install the latest PULSE APK onto your connected Android phone via ADB
APK_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/../godot/build" && pwd)/pulse_tensorgrid.apk"

if [ ! -f "$APK_PATH" ]; then
    echo "Error: APK not found at $APK_PATH."
    echo "Please export the APK in Godot first (Project -> Export -> Android)."
    exit 1
fi

echo "Checking connected ADB devices..."
adb devices

echo "Installing $APK_PATH ..."
adb install -r "$APK_PATH"
echo "Successfully installed PULSE to your phone!"
