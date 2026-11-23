#!/bin/bash
# ==============================================================================
# PULSE - Surface Pro 4 (Linux Mint) Quick Setup Script
# ==============================================================================
# Run this once on your Linux Mint Surface Pro 4:
#   chmod +x setup_surface_linuxmint.sh
#   ./setup_surface_linuxmint.sh
# ==============================================================================

set -e

echo "=== [1/4] Updating package lists & installing tools ==="
sudo apt-get update -y
sudo apt-get install -y git adb curl wget unzip

echo "=== [2/4] Setting up Godot 4 for Linux ==="
mkdir -p "$HOME/godot_bin"
cd "$HOME/godot_bin"

GODOT_VERSION="4.3-stable"
GODOT_ZIP="Godot_v${GODOT_VERSION}_linux.x86_64.zip"
GODOT_EXEC="Godot_v${GODOT_VERSION}_linux.x86_64"

if [ ! -f "$GODOT_EXEC" ]; then
    echo "Downloading Godot 4 ($GODOT_VERSION)..."
    wget -c "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/${GODOT_ZIP}"
    unzip -o "$GODOT_ZIP"
    chmod +x "$GODOT_EXEC"
    sudo ln -sf "$HOME/godot_bin/$GODOT_EXEC" /usr/local/bin/godot
    echo "Godot 4 installed! Run it anytime by typing 'godot' in terminal."
else
    echo "Godot 4 binary already exists in $HOME/godot_bin."
fi

echo "=== [3/4] Enabling Android Debugging (ADB) for Samsung Phone ==="
# Add standard android udev rules for Samsung
echo 'SUBSYSTEM=="usb", ATTR{idVendor}=="04e8", MODE="0666", GROUP="plugdev"' | sudo tee /etc/udev/rules.d/51-android.rules > /dev/null
sudo udevadm control --reload-rules
adb start-server

echo "=== [4/4] Setup Complete! ==="
echo "To open PULSE in Godot on your Surface Pro 4:"
echo "1. Run: godot -e --path $(dirname "$(readlink -f "$0")")/../godot"
echo "   OR simply open Godot and select the 'godot' folder inside pulse."
