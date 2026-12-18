param([string]$Godot = "godot")
$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
& $Godot --headless --path $projectRoot --editor --import --quit
if ($LASTEXITCODE -ne 0) { throw "Falha ao importar o projeto." }
& $Godot --headless --fixed-fps 120 --path $projectRoot --script res://tests/smoke.gd
if ($LASTEXITCODE -ne 0) { throw "Falha nos testes do protótipo." }
& $Godot --headless --fixed-fps 120 --path $projectRoot --script res://tests/reverse.gd
if ($LASTEXITCODE -ne 0) { throw "Falha nos testes de ré." }
& $Godot --headless --fixed-fps 120 --path $projectRoot --script res://tests/immersion.gd
if ($LASTEXITCODE -ne 0) { throw "Falha nos testes de cockpit e feedback." }
& $Godot --headless --fixed-fps 120 --path $projectRoot --script res://tests/smoke.gd -- --reference
if ($LASTEXITCODE -ne 0) { throw "Falha na física da nova cena visual." }
& $Godot --headless --fixed-fps 120 --path $projectRoot --script res://tests/reference_integration.gd
if ($LASTEXITCODE -ne 0) { throw "Falha na integração do cockpit detalhado." }
& $Godot --headless --fixed-fps 120 --path $projectRoot --script res://tests/brakes.gd
if ($LASTEXITCODE -ne 0) { throw "Falha nos testes de frenagem." }
& $Godot --headless --fixed-fps 120 --path $projectRoot --script res://tests/pov_regression.gd
if ($LASTEXITCODE -ne 0) { throw "Falha nos testes de câmera interna." }
& $Godot --headless --path $projectRoot --script res://tests/environment_lighting.gd
if ($LASTEXITCODE -ne 0) { throw "Falha nos testes de iluminação e reflexos." }
& $Godot --headless --fixed-fps 120 --path $projectRoot --script res://tests/high_speed.gd
if ($LASTEXITCODE -ne 0) { throw "Falha no teste de 200 km/h." }
& $Godot --headless --fixed-fps 120 --path $projectRoot --script res://tests/stability_engine.gd
if ($LASTEXITCODE -ne 0) { throw "Falha nos testes de estabilidade e transmissão." }
& $Godot --headless --fixed-fps 120 --path $projectRoot --script res://tests/stability_track.gd
if ($LASTEXITCODE -ne 0) { throw "Falha na recuperação de trajetória na reta." }

