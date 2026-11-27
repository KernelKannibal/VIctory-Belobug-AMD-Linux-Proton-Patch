#!/usr/bin/env fish

echo "Starting GTA 6 now..."

pwsh -NoProfile -Command "./scripts/play.ps1 -Exe '/home/ty/Documents/GTA 6/Game/game_scarlett_master.exe' -Safe -More @{VICTORY_OUTPUT='1920x1080'; VICTORY_AMBIENT_SETTLE='0'}"
