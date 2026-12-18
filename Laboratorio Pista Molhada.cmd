@echo off
cd /d "%~dp0"
start "Laboratorio Pista Molhada" "%~dp0tools\godot\Godot_v4.6.3-stable_win64.exe" --path "%~dp0." res://scenes/wet_track_lab.tscn
