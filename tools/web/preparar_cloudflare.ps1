$ErrorActionPreference = "Stop"
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$source = Join-Path $projectRoot "build\web"
$destination = Join-Path $projectRoot "build\web-cloudflare"
if (-not (Test-Path (Join-Path $source "index.html"))) { throw "Exporte primeiro o Brick Rush para web." }
New-Item -ItemType Directory -Force -Path $destination | Out-Null
$files = @("index.html", "index.js", "index.png", "index.icon.png", "index.apple-touch-icon.png", "index.audio.worklet.js", "index.audio.position.worklet.js")
foreach ($name in $files) {
    $path = Join-Path $source $name
    if (Test-Path -LiteralPath $path) { Copy-Item -LiteralPath $path -Destination $destination -Force }
}
foreach ($name in @("index.pck", "index.wasm")) {
    if (-not (Test-Path -LiteralPath (Join-Path $source $name))) { throw "Falta o arquivo $name." }
}
Write-Host "Arquivos pequenos preparados em $destination"
Write-Host "Arquivos grandes para R2: $(Join-Path $source 'index.pck') e $(Join-Path $source 'index.wasm')"
