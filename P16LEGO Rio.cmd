@echo off
cd /d "%~dp0"
start "P16LEGO - Rio" "%~dp0tools\godot\Godot_v4.6.3-stable_win64.exe" --path "%~dp0." res://scenes/cristo_technic.tscn -- --rio-p16lego-play
