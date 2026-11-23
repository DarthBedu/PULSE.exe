#!/bin/bash
# Launch PULSE game directly on Linux Mint without editor
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../godot" && pwd)"
godot --path "$PROJECT_DIR"
