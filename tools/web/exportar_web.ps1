$ErrorActionPreference = "Stop"
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$godot = Join-Path $projectRoot "tools\godot\Godot_v4.6.3-stable_win64_console.exe"
$outputDirectory = Join-Path $projectRoot "build\web"
New-Item -ItemType Directory -Force -Path $outputDirectory | Out-Null
& $godot --headless --path $projectRoot --audio-driver Dummy --export-release "Brick Rush Web" (Join-Path $outputDirectory "index.html")
if ($LASTEXITCODE -ne 0) { throw "A exportação web falhou. Verifique se os modelos de exportação do Godot 4.6.3 estão instalados." }
Write-Host "Exportação concluída em $outputDirectory"
