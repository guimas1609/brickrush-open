@echo off
cd /d "%~dp0"
start "LEGO Racing - Treino seco leve" "%~dp0tools\godot\Godot_v4.6.3-stable_win64.exe" --path "%~dp0." --rendering-method gl_compatibility res://scenes/main.tscn
