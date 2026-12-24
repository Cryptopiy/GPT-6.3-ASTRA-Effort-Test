#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p ../win ../linux
godot --headless --import
godot --headless --export-release Windows ../win/VelaCoast.exe
godot --headless --export-release Linux ../linux/VelaCoast.x86_64
