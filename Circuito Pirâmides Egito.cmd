@echo off
cd /d "%~dp0"
start "Circuito das Pirâmides" "%~dp0tools\godot\Godot_v4.6.3-stable_win64.exe" --path "%~dp0." res://scenes/egypt_pyramids.tscn
