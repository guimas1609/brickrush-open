@echo off
cd /d "%~dp0"
start "P16.3 Studio" "%~dp0tools\godot\Godot_v4.6.3-stable_win64.exe" --path "%~dp0." res://scenes/p163_studio.tscn
