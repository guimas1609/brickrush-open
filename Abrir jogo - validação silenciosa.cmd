@echo off
cd /d "%~dp0"
start "LEGO Racing - validação silenciosa" "%~dp0tools\godot\Godot_v4.6.3-stable_win64.exe" --audio-driver Dummy --rendering-method gl_compatibility --log-file "%~dp0_godot_session.log" --path "%~dp0."
