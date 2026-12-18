@echo off
cd /d "%~dp0"
if not exist "%~dp0tools\godot\Godot_v4.6.3-stable_win64.exe" (
  echo Baixe o pacote Windows completo na pagina Releases ou importe project.godot no Godot 4.6.3.
  pause
  exit /b 1
)
start "Brick Rush - Editor" "%~dp0tools\godot\Godot_v4.6.3-stable_win64.exe" --editor --path "%~dp0."
