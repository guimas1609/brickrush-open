@echo off
cd /d "%~dp0"
start "Revisao Pintura" "%~dp0tools\godot\Godot_v4.6.3-stable_win64.exe" --path "%~dp0." res://scenes/paint_review_lab.tscn
